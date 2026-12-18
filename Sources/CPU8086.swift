import Foundation

/// 8086 リアルモード CPU コア（インタプリタ方式）。
/// 1MB メモリ、セグメント:オフセット addressing、主要命令セットを実装。
/// 286 以降の命令（0F escape、プロテクトモード等）は未実装で、
/// 遭遇したら halted = true になり lastError に理由が入る。
final class CPU8086 {
    // 汎用レジスタ
    var ax: UInt16 = 0
    var bx: UInt16 = 0
    var cx: UInt16 = 0
    var dx: UInt16 = 0
    var si: UInt16 = 0
    var di: UInt16 = 0
    var bp: UInt16 = 0
    var sp: UInt16 = 0
    // セグメントレジスタ
    var cs: UInt16 = 0
    var ds: UInt16 = 0
    var es: UInt16 = 0
    var ss: UInt16 = 0
    var ip: UInt16 = 0
    // フラグ
    var cf = false
    var pf = false
    var af = false
    var zf = false
    var sf = false
    var tf = false
    var intFlag = false
    var df = false
    var of = false

    var memory = [UInt8](repeating: 0, count: 1 << 20)
    var halted = false
    var lastError: String? = nil
    var executed: Int64 = 0

    /// 割り込みフック。true を返したら処理済み（BIOS エミュレーション用）。
    var onInterrupt: ((UInt8, CPU8086) -> Bool)? = nil
    var onPortRead: ((UInt16) -> UInt8)? = nil
    var onPortWrite: ((UInt16, UInt8) -> Void)? = nil

    func reset() {
        ax = 0; bx = 0; cx = 0; dx = 0
        si = 0; di = 0; bp = 0; sp = 0
        cs = 0xF000; ds = 0; es = 0; ss = 0
        ip = 0xFFF0
        cf = false; pf = false; af = false; zf = false; sf = false
        tf = false; intFlag = false; df = false; of = false
        halted = false
        lastError = nil
        executed = 0
    }

    // MARK: - メモリ

    func phys(_ seg: UInt16, _ off: UInt16) -> Int {
        (Int(seg) << 4 + Int(off)) & 0xF_FFFF
    }

    func read8(seg: UInt16, off: UInt16) -> UInt8 {
        memory[phys(seg, off)]
    }

    func write8(seg: UInt16, off: UInt16, _ value: UInt8) {
        memory[phys(seg, off)] = value
    }

    func read16(seg: UInt16, off: UInt16) -> UInt16 {
        let lo = UInt16(read8(seg: seg, off: off))
        let hi = UInt16(read8(seg: seg, off: off &+ 1))
        return lo | (hi << 8)
    }

    func write16(seg: UInt16, off: UInt16, _ value: UInt16) {
        write8(seg: seg, off: off, UInt8(value & 0xFF))
        write8(seg: seg, off: off &+ 1, UInt8(value >> 8))
    }

    func loadBytes(at address: Int, _ bytes: [UInt8]) {
        for (i, b) in bytes.enumerated() {
            memory[(address + i) & 0xF_FFFF] = b
        }
    }

    // MARK: - フェッチ

    private func fetch8() -> UInt8 {
        let v = read8(seg: cs, off: ip)
        ip &+= 1
        return v
    }

    private func fetch16() -> UInt16 {
        let lo = UInt16(fetch8())
        let hi = UInt16(fetch8())
        return lo | (hi << 8)
    }

    private func push16(_ value: UInt16) {
        sp &-= 2
        write16(seg: ss, off: sp, value)
    }

    private func pop16() -> UInt16 {
        let v = read16(seg: ss, off: sp)
        sp &+= 2
        return v
    }

    // MARK: - レジスタアクセス

    func getReg8(_ index: Int) -> UInt8 {
        switch index {
        case 0: return UInt8(ax & 0xFF)
        case 1: return UInt8(cx & 0xFF)
        case 2: return UInt8(dx & 0xFF)
        case 3: return UInt8(bx & 0xFF)
        case 4: return UInt8(ax >> 8)
        case 5: return UInt8(cx >> 8)
        case 6: return UInt8(dx >> 8)
        default: return UInt8(bx >> 8)
        }
    }

    func setReg8(_ index: Int, _ value: UInt8) {
        switch index {
        case 0: ax = (ax & 0xFF00) | UInt16(value)
        case 1: cx = (cx & 0xFF00) | UInt16(value)
        case 2: dx = (dx & 0xFF00) | UInt16(value)
        case 3: bx = (bx & 0xFF00) | UInt16(value)
        case 4: ax = (ax & 0x00FF) | (UInt16(value) << 8)
        case 5: cx = (cx & 0x00FF) | (UInt16(value) << 8)
        case 6: dx = (dx & 0x00FF) | (UInt16(value) << 8)
        default: bx = (bx & 0x00FF) | (UInt16(value) << 8)
        }
    }

    func getReg16(_ index: Int) -> UInt16 {
        switch index {
        case 0: return ax
        case 1: return cx
        case 2: return dx
        case 3: return bx
        case 4: return sp
        case 5: return bp
        case 6: return si
        default: return di
        }
    }

    func setReg16(_ index: Int, _ value: UInt16) {
        switch index {
        case 0: ax = value
        case 1: cx = value
        case 2: dx = value
        case 3: bx = value
        case 4: sp = value
        case 5: bp = value
        case 6: si = value
        default: di = value
        }
    }

    func getSeg(_ index: Int) -> UInt16 {
        switch index & 3 {
        case 0: return es
        case 1: return cs
        case 2: return ss
        default: return ds
        }
    }

    func setSeg(_ index: Int, _ value: UInt16) {
        switch index & 3 {
        case 0: es = value
        case 1: cs = value
        case 2: ss = value
        default: ds = value
        }
    }

    var flagsWord: UInt16 {
        var f: UInt16 = 0x0002
        if cf { f |= 0x0001 }
        if pf { f |= 0x0004 }
        if af { f |= 0x0010 }
        if zf { f |= 0x0040 }
        if sf { f |= 0x0080 }
        if tf { f |= 0x0100 }
        if intFlag { f |= 0x0200 }
        if df { f |= 0x0400 }
        if of { f |= 0x0800 }
        return f
    }

    func setFlagsWord(_ f: UInt16) {
        cf = f & 0x0001 != 0
        pf = f & 0x0004 != 0
        af = f & 0x0010 != 0
        zf = f & 0x0040 != 0
        sf = f & 0x0080 != 0
        tf = f & 0x0100 != 0
        intFlag = f & 0x0200 != 0
        df = f & 0x0400 != 0
        of = f & 0x0800 != 0
    }

    // MARK: - ModRM

    struct ModRM {
        var mod: Int
        var reg: Int
        var rm: Int
        var ea: UInt16?       // nil ならレジスタ直接
        var segment: UInt16   // ea 使用時のセグメント
    }

    private func decodeModRM(segOverride: UInt16?) -> ModRM {
        let byte = fetch8()
        let mod = Int(byte >> 6)
        let reg = Int((byte >> 3) & 7)
        let rm = Int(byte & 7)
        if mod == 3 {
            return ModRM(mod: mod, reg: reg, rm: rm, ea: nil, segment: ds)
        }
        var base: UInt16
        var useSS = false
        switch rm {
        case 0: base = bx &+ si
        case 1: base = bx &+ di
        case 2: base = bp &+ si; useSS = true
        case 3: base = bp &+ di; useSS = true
        case 4: base = si
        case 5: base = di
        case 6:
            if mod == 0 {
                base = fetch16()
            } else {
                base = bp; useSS = true
            }
        default: base = bx
        }
        if mod == 1 {
            base &+= UInt16(bitPattern: Int16(Int8(bitPattern: fetch8())))
        } else if mod == 2 {
            base &+= fetch16()
        }
        let segment = segOverride ?? (useSS ? ss : ds)
        return ModRM(mod: mod, reg: reg, rm: rm, ea: base, segment: segment)
    }

    private func readRM8(_ m: ModRM) -> UInt8 {
        if let ea = m.ea { return read8(seg: m.segment, off: ea) }
        return getReg8(m.rm)
    }

    private func writeRM8(_ m: ModRM, _ value: UInt8) {
        if let ea = m.ea { write8(seg: m.segment, off: ea, value) }
        else { setReg8(m.rm, value) }
    }

    private func readRM16(_ m: ModRM) -> UInt16 {
        if let ea = m.ea { return read16(seg: m.segment, off: ea) }
        return getReg16(m.rm)
    }

    private func writeRM16(_ m: ModRM, _ value: UInt16) {
        if let ea = m.ea { write16(seg: m.segment, off: ea, value) }
        else { setReg16(m.rm, value) }
    }

    // MARK: - フラグ計算

    private func setSZP(_ result: UInt32, width: Int) {
        let mask: UInt32 = width == 8 ? 0xFF : 0xFFFF
        let r = result & mask
        zf = r == 0
        sf = r & (width == 8 ? 0x80 : 0x8000) != 0
        var low = UInt8(r & 0xFF)
        low ^= low >> 4
        low ^= low >> 2
        low ^= low >> 1
        pf = low & 1 == 0
    }

    /// ALU 演算。op: 0 ADD 1 OR 2 ADC 3 SBB 4 AND 5 SUB 6 XOR 7 CMP
    private func alu(_ op: Int, _ a: UInt32, _ b: UInt32, width: Int) -> UInt32 {
        let mask: UInt32 = width == 8 ? 0xFF : 0xFFFF
        let sign: UInt32 = width == 8 ? 0x80 : 0x8000
        let x = a & mask
        let y = b & mask
        var result: UInt32
        switch op {
        case 0, 2: // ADD / ADC
            let carry: UInt32 = (op == 2 && cf) ? 1 : 0
            let sum = x + y + carry
            result = sum & mask
            cf = sum > mask
            af = (x & 0xF) + (y & 0xF) + carry > 0xF
            of = (x ^ result) & (y ^ result) & sign != 0
        case 3, 5, 7: // SBB / SUB / CMP
            let carry: UInt32 = (op == 3 && cf) ? 1 : 0
            let diff = Int32(x) - Int32(y) - Int32(carry)
            result = UInt32(bitPattern: diff) & mask
            cf = diff < 0
            af = Int32(x & 0xF) - Int32(y & 0xF) - Int32(carry) < 0
            of = (x ^ y) & (x ^ result) & sign != 0
        case 1: result = x | y; cf = false; of = false; af = false
        case 4: result = x & y; cf = false; of = false; af = false
        default: result = x ^ y; cf = false; of = false; af = false
        }
        setSZP(result, width: width)
        return result
    }

    private func incDec(_ value: UInt32, increment: Bool, width: Int) -> UInt32 {
        let savedCF = cf
        let r = alu(increment ? 0 : 5, value, 1, width: width)
        cf = savedCF
        return r
    }

    private func condition(_ cc: Int) -> Bool {
        switch cc {
        case 0: return of
        case 1: return !of
        case 2: return cf
        case 3: return !cf
        case 4: return zf
        case 5: return !zf
        case 6: return cf || zf
        case 7: return !cf && !zf
        case 8: return sf
        case 9: return !sf
        case 10: return pf
        case 11: return !pf
        case 12: return sf != of
        case 13: return sf == of
        case 14: return zf || (sf != of)
        default: return !zf && (sf == of)
        }
    }

    private func doInterrupt(_ number: UInt8) {
        if let hook = onInterrupt, hook(number, self) {
            return
        }
        push16(flagsWord)
        push16(cs)
        push16(ip)
        intFlag = false
        tf = false
        ip = read16(seg: 0, off: UInt16(number) * 4)
        cs = read16(seg: 0, off: UInt16(number) * 4 + 2)
    }

    private func fail(_ message: String) {
        halted = true
        lastError = message
    }

    // MARK: - 実行

    func run(maxSteps: Int) {
        var steps = 0
        while !halted && steps < maxSteps {
            step()
            steps += 1
        }
    }

    func step() {
        if halted { return }
        executed += 1
        var segOverride: UInt16? = nil
        var rep: UInt8? = nil
        var opcode = fetch8()
        // プレフィックス
        while true {
            switch opcode {
            case 0x26: segOverride = es
            case 0x2E: segOverride = cs
            case 0x36: segOverride = ss
            case 0x3E: segOverride = ds
            case 0xF0: break // LOCK は無視
            case 0xF2, 0xF3: rep = opcode
            default:
                execute(opcode, segOverride: segOverride, rep: rep)
                return
            }
            opcode = fetch8()
        }
    }

    private func execute(_ opcode: UInt8, segOverride: UInt16?, rep: UInt8?) {
        let op = Int(opcode)
        switch opcode {
        // MOV r/m, reg / reg, r/m
        case 0x88:
            let m = decodeModRM(segOverride: segOverride)
            writeRM8(m, getReg8(m.reg))
        case 0x89:
            let m = decodeModRM(segOverride: segOverride)
            writeRM16(m, getReg16(m.reg))
        case 0x8A:
            let m = decodeModRM(segOverride: segOverride)
            setReg8(m.reg, readRM8(m))
        case 0x8B:
            let m = decodeModRM(segOverride: segOverride)
            setReg16(m.reg, readRM16(m))
        case 0x8C:
            let m = decodeModRM(segOverride: segOverride)
            writeRM16(m, getSeg(m.reg))
        case 0x8E:
            let m = decodeModRM(segOverride: segOverride)
            setSeg(m.reg, readRM16(m))
        case 0x8D: // LEA
            let m = decodeModRM(segOverride: segOverride)
            if let ea = m.ea { setReg16(m.reg, ea) } else { fail("LEA with register operand") }
        case 0x8F: // POP r/m16
            let m = decodeModRM(segOverride: segOverride)
            writeRM16(m, pop16())
        case 0xC4, 0xC5: // LES / LDS
            let m = decodeModRM(segOverride: segOverride)
            guard let ea = m.ea else { fail("LES/LDS with register operand"); return }
            setReg16(m.reg, read16(seg: m.segment, off: ea))
            let segValue = read16(seg: m.segment, off: ea &+ 2)
            if opcode == 0xC4 { es = segValue } else { ds = segValue }
        case 0xA0:
            let addr = fetch16()
            setReg8(0, read8(seg: segOverride ?? ds, off: addr))
        case 0xA1:
            let addr = fetch16()
            ax = read16(seg: segOverride ?? ds, off: addr)
        case 0xA2:
            let addr = fetch16()
            write8(seg: segOverride ?? ds, off: addr, getReg8(0))
        case 0xA3:
            let addr = fetch16()
            write16(seg: segOverride ?? ds, off: addr, ax)
        case 0xB0...0xB7:
            setReg8(op - 0xB0, fetch8())
        case 0xB8...0xBF:
            setReg16(op - 0xB8, fetch16())
        case 0xC6:
            let m = decodeModRM(segOverride: segOverride)
            writeRM8(m, fetch8())
        case 0xC7:
            let m = decodeModRM(segOverride: segOverride)
            writeRM16(m, fetch16())

        // ALU r/m, reg 形式（00-3D のうち下位3bit <= 5）
        case 0x00...0x3D where (op & 7) <= 5:
            let aluOp = op >> 3
            let form = op & 7
            switch form {
            case 0:
                let m = decodeModRM(segOverride: segOverride)
                let r = alu(aluOp, UInt32(readRM8(m)), UInt32(getReg8(m.reg)), width: 8)
                if aluOp != 7 { writeRM8(m, UInt8(r)) }
            case 1:
                let m = decodeModRM(segOverride: segOverride)
                let r = alu(aluOp, UInt32(readRM16(m)), UInt32(getReg16(m.reg)), width: 16)
                if aluOp != 7 { writeRM16(m, UInt16(r)) }
            case 2:
                let m = decodeModRM(segOverride: segOverride)
                let r = alu(aluOp, UInt32(getReg8(m.reg)), UInt32(readRM8(m)), width: 8)
                if aluOp != 7 { setReg8(m.reg, UInt8(r)) }
            case 3:
                let m = decodeModRM(segOverride: segOverride)
                let r = alu(aluOp, UInt32(getReg16(m.reg)), UInt32(readRM16(m)), width: 16)
                if aluOp != 7 { setReg16(m.reg, UInt16(r)) }
            case 4:
                let imm = fetch8()
                let r = alu(aluOp, UInt32(getReg8(0)), UInt32(imm), width: 8)
                if aluOp != 7 { setReg8(0, UInt8(r)) }
            default:
                let imm = fetch16()
                let r = alu(aluOp, UInt32(ax), UInt32(imm), width: 16)
                if aluOp != 7 { ax = UInt16(r) }
            }

        // ALU 即値グループ
        case 0x80:
            let m = decodeModRM(segOverride: segOverride)
            let imm = fetch8()
            let r = alu(m.reg, UInt32(readRM8(m)), UInt32(imm), width: 8)
            if m.reg != 7 { writeRM8(m, UInt8(r)) }
        case 0x81:
            let m = decodeModRM(segOverride: segOverride)
            let imm = fetch16()
            let r = alu(m.reg, UInt32(readRM16(m)), UInt32(imm), width: 16)
            if m.reg != 7 { writeRM16(m, UInt16(r)) }
        case 0x83:
            let m = decodeModRM(segOverride: segOverride)
            let imm = UInt16(bitPattern: Int16(Int8(bitPattern: fetch8())))
            let r = alu(m.reg, UInt32(readRM16(m)), UInt32(imm), width: 16)
            if m.reg != 7 { writeRM16(m, UInt16(r)) }

        // TEST / XCHG
        case 0x84:
            let m = decodeModRM(segOverride: segOverride)
            _ = alu(4, UInt32(readRM8(m)), UInt32(getReg8(m.reg)), width: 8)
        case 0x85:
            let m = decodeModRM(segOverride: segOverride)
            _ = alu(4, UInt32(readRM16(m)), UInt32(getReg16(m.reg)), width: 16)
        case 0xA8:
            _ = alu(4, UInt32(getReg8(0)), UInt32(fetch8()), width: 8)
        case 0xA9:
            _ = alu(4, UInt32(ax), UInt32(fetch16()), width: 16)
        case 0x86:
            let m = decodeModRM(segOverride: segOverride)
            let a = readRM8(m)
            writeRM8(m, getReg8(m.reg))
            setReg8(m.reg, a)
        case 0x87:
            let m = decodeModRM(segOverride: segOverride)
            let a = readRM16(m)
            writeRM16(m, getReg16(m.reg))
            setReg16(m.reg, a)
        case 0x91...0x97:
            let idx = op - 0x90
            let a = ax
            ax = getReg16(idx)
            setReg16(idx, a)

        // INC / DEC / PUSH / POP レジスタ
        case 0x40...0x47:
            let idx = op - 0x40
            setReg16(idx, UInt16(incDec(UInt32(getReg16(idx)), increment: true, width: 16)))
        case 0x48...0x4F:
            let idx = op - 0x48
            setReg16(idx, UInt16(incDec(UInt32(getReg16(idx)), increment: false, width: 16)))
        case 0x50...0x57:
            push16(getReg16(op - 0x50))
        case 0x58...0x5F:
            setReg16(op - 0x58, pop16())
        case 0x06, 0x0E, 0x16, 0x1E:
            push16(getSeg(op >> 3))
        case 0x07, 0x17, 0x1F:
            setSeg(op >> 3, pop16())
        case 0x9C: push16(flagsWord)
        case 0x9D: setFlagsWord(pop16())
        case 0x9E: // SAHF
            let ah = getReg8(4)
            sf = ah & 0x80 != 0; zf = ah & 0x40 != 0; af = ah & 0x10 != 0
            pf = ah & 0x04 != 0; cf = ah & 0x01 != 0
        case 0x9F: // LAHF
            var ah: UInt8 = 0x02
            if sf { ah |= 0x80 }
            if zf { ah |= 0x40 }
            if af { ah |= 0x10 }
            if pf { ah |= 0x04 }
            if cf { ah |= 0x01 }
            setReg8(4, ah)

        // 分岐
        case 0x70...0x7F:
            let rel = Int16(Int8(bitPattern: fetch8()))
            if condition(op - 0x70) { ip = ip &+ UInt16(bitPattern: rel) }
        case 0xE0...0xE3: // LOOPNE / LOOPE / LOOP / JCXZ
            let rel = Int16(Int8(bitPattern: fetch8()))
            if op != 0xE3 { cx &-= 1 }
            let take: Bool
            switch op {
            case 0xE0: take = cx != 0 && !zf
            case 0xE1: take = cx != 0 && zf
            case 0xE2: take = cx != 0
            default: take = cx == 0
            }
            if take { ip = ip &+ UInt16(bitPattern: rel) }
        case 0xE8: // CALL rel16
            let rel = Int16(bitPattern: fetch16())
            push16(ip)
            ip = ip &+ UInt16(bitPattern: rel)
        case 0xE9:
            let rel = Int16(bitPattern: fetch16())
            ip = ip &+ UInt16(bitPattern: rel)
        case 0xEB:
            let rel = Int16(Int8(bitPattern: fetch8()))
            ip = ip &+ UInt16(bitPattern: rel)
        case 0xEA: // JMP far
            let newIP = fetch16()
            let newCS = fetch16()
            ip = newIP
            cs = newCS
        case 0x9A: // CALL far
            let newIP = fetch16()
            let newCS = fetch16()
            push16(cs)
            push16(ip)
            ip = newIP
            cs = newCS
        case 0xC3:
            ip = pop16()
        case 0xC2:
            let imm = fetch16()
            ip = pop16()
            sp &+= imm
        case 0xCB:
            ip = pop16()
            cs = pop16()
        case 0xCA:
            let imm = fetch16()
            ip = pop16()
            cs = pop16()
            sp &+= imm

        // 割り込み
        case 0xCD:
            doInterrupt(fetch8())
        case 0xCC:
            doInterrupt(3)
        case 0xCE:
            if of { doInterrupt(4) }
        case 0xCF:
            ip = pop16()
            cs = pop16()
            setFlagsWord(pop16())

        // FE / FF グループ
        case 0xFE:
            let m = decodeModRM(segOverride: segOverride)
            switch m.reg {
            case 0: writeRM8(m, UInt8(incDec(UInt32(readRM8(m)), increment: true, width: 8)))
            case 1: writeRM8(m, UInt8(incDec(UInt32(readRM8(m)), increment: false, width: 8)))
            default: fail("FE /\(m.reg) unimplemented")
            }
        case 0xFF:
            let m = decodeModRM(segOverride: segOverride)
            switch m.reg {
            case 0: writeRM16(m, UInt16(incDec(UInt32(readRM16(m)), increment: true, width: 16)))
            case 1: writeRM16(m, UInt16(incDec(UInt32(readRM16(m)), increment: false, width: 16)))
            case 2:
                let target = readRM16(m)
                push16(ip)
                ip = target
            case 3:
                guard let ea = m.ea else { fail("CALL far register"); return }
                let newIP = read16(seg: m.segment, off: ea)
                let newCS = read16(seg: m.segment, off: ea &+ 2)
                push16(cs)
                push16(ip)
                ip = newIP
                cs = newCS
            case 4:
                ip = readRM16(m)
            case 5:
                guard let ea = m.ea else { fail("JMP far register"); return }
                ip = read16(seg: m.segment, off: ea)
                cs = read16(seg: m.segment, off: ea &+ 2)
            case 6:
                push16(readRM16(m))
            default:
                fail("FF /\(m.reg) unimplemented")
            }

        // シフトグループ D0-D3
        case 0xD0...0xD3:
            let m = decodeModRM(segOverride: segOverride)
            let width = (op & 1) == 0 ? 8 : 16
            var count = (op & 2) == 0 ? 1 : Int(getReg8(1))
            if count == 0 { return }
            count &= 0x1F
            let mask: UInt32 = width == 8 ? 0xFF : 0xFFFF
            let sign: UInt32 = width == 8 ? 0x80 : 0x8000
            var value: UInt32 = width == 8 ? UInt32(readRM8(m)) : UInt32(readRM16(m))
            for _ in 0..<count {
                switch m.reg {
                case 0: // ROL
                    cf = value & sign != 0
                    value = ((value << 1) | (cf ? 1 : 0)) & mask
                case 1: // ROR
                    cf = value & 1 != 0
                    value = (value >> 1) | (cf ? sign : 0)
                case 2: // RCL
                    let newCF = value & sign != 0
                    value = ((value << 1) | (cf ? 1 : 0)) & mask
                    cf = newCF
                case 3: // RCR
                    let newCF = value & 1 != 0
                    value = (value >> 1) | (cf ? sign : 0)
                    cf = newCF
                case 4, 6: // SHL / SAL
                    cf = value & sign != 0
                    value = (value << 1) & mask
                case 5: // SHR
                    cf = value & 1 != 0
                    value >>= 1
                default: // SAR
                    cf = value & 1 != 0
                    value = (value >> 1) | (value & sign)
                }
            }
            if m.reg >= 4 { setSZP(value, width: width) }
            if count == 1 {
                switch m.reg {
                case 0, 2, 4, 6: of = (value & sign != 0) != cf
                case 1, 3: of = (value & sign != 0) != (value & (sign >> 1) != 0)
                case 5: of = false
                default: of = false
                }
            }
            if width == 8 { writeRM8(m, UInt8(value)) } else { writeRM16(m, UInt16(value)) }

        // F6 / F7 グループ
        case 0xF6, 0xF7:
            let m = decodeModRM(segOverride: segOverride)
            let width = opcode == 0xF6 ? 8 : 16
            switch m.reg {
            case 0: // TEST imm
                if width == 8 {
                    _ = alu(4, UInt32(readRM8(m)), UInt32(fetch8()), width: 8)
                } else {
                    _ = alu(4, UInt32(readRM16(m)), UInt32(fetch16()), width: 16)
                }
            case 2: // NOT
                if width == 8 { writeRM8(m, ~readRM8(m)) }
                else { writeRM16(m, ~readRM16(m)) }
            case 3: // NEG
                if width == 8 {
                    let v = readRM8(m)
                    let r = alu(5, 0, UInt32(v), width: 8)
                    cf = v != 0
                    writeRM8(m, UInt8(r))
                } else {
                    let v = readRM16(m)
                    let r = alu(5, 0, UInt32(v), width: 16)
                    cf = v != 0
                    writeRM16(m, UInt16(r))
                }
            case 4: // MUL
                if width == 8 {
                    let r = UInt32(getReg8(0)) * UInt32(readRM8(m))
                    ax = UInt16(r)
                    cf = r > 0xFF; of = cf
                } else {
                    let r = UInt32(ax) * UInt32(readRM16(m))
                    ax = UInt16(r & 0xFFFF)
                    dx = UInt16(r >> 16)
                    cf = dx != 0; of = cf
                }
            case 5: // IMUL
                if width == 8 {
                    let r = Int32(Int8(bitPattern: getReg8(0))) * Int32(Int8(bitPattern: readRM8(m)))
                    ax = UInt16(bitPattern: Int16(r))
                    cf = r < -128 || r > 127; of = cf
                } else {
                    let r = Int32(Int16(bitPattern: ax)) * Int32(Int16(bitPattern: readRM16(m)))
                    ax = UInt16(bitPattern: Int16(truncatingIfNeeded: r))
                    dx = UInt16(bitPattern: Int16(truncatingIfNeeded: r >> 16))
                    cf = r < -32768 || r > 32767; of = cf
                }
            case 6: // DIV
                if width == 8 {
                    let divisor = UInt32(readRM8(m))
                    if divisor == 0 { doInterrupt(0); return }
                    let quot = UInt32(ax) / divisor
                    let rem = UInt32(ax) % divisor
                    if quot > 0xFF { doInterrupt(0); return }
                    setReg8(0, UInt8(quot))
                    setReg8(4, UInt8(rem))
                } else {
                    let divisor = UInt32(readRM16(m))
                    if divisor == 0 { doInterrupt(0); return }
                    let dividend = (UInt32(dx) << 16) | UInt32(ax)
                    let quot = dividend / divisor
                    let rem = dividend % divisor
                    if quot > 0xFFFF { doInterrupt(0); return }
                    ax = UInt16(quot)
                    dx = UInt16(rem)
                }
            case 7: // IDIV
                if width == 8 {
                    let divisor = Int32(Int8(bitPattern: readRM8(m)))
                    if divisor == 0 { doInterrupt(0); return }
                    let dividend = Int32(Int16(bitPattern: ax))
                    let quot = dividend / divisor
                    let rem = dividend % divisor
                    if quot < -128 || quot > 127 { doInterrupt(0); return }
                    setReg8(0, UInt8(bitPattern: Int8(quot)))
                    setReg8(4, UInt8(bitPattern: Int8(rem)))
                } else {
                    let divisor = Int32(Int16(bitPattern: readRM16(m)))
                    if divisor == 0 { doInterrupt(0); return }
                    let dividend = Int32(bitPattern: (UInt32(dx) << 16) | UInt32(ax))
                    let quot = dividend / divisor
                    let rem = dividend % divisor
                    if quot < -32768 || quot > 32767 { doInterrupt(0); return }
                    ax = UInt16(bitPattern: Int16(quot))
                    dx = UInt16(bitPattern: Int16(rem))
                }
            default:
                fail("F6/F7 /\(m.reg) unimplemented")
            }

        // 文字列命令
        case 0xA4, 0xA5, 0xA6, 0xA7, 0xAA, 0xAB, 0xAC, 0xAD, 0xAE, 0xAF:
            executeString(opcode, segOverride: segOverride, rep: rep)

        // IN / OUT
        case 0xE4:
            let port = UInt16(fetch8())
            setReg8(0, onPortRead?(port) ?? 0xFF)
        case 0xE5:
            let port = UInt16(fetch8())
            let lo = onPortRead?(port) ?? 0xFF
            let hi = onPortRead?(port &+ 1) ?? 0xFF
            ax = UInt16(lo) | (UInt16(hi) << 8)
        case 0xE6:
            let port = UInt16(fetch8())
            onPortWrite?(port, getReg8(0))
        case 0xE7:
            let port = UInt16(fetch8())
            onPortWrite?(port, UInt8(ax & 0xFF))
            onPortWrite?(port &+ 1, UInt8(ax >> 8))
        case 0xEC:
            setReg8(0, onPortRead?(dx) ?? 0xFF)
        case 0xED:
            let lo = onPortRead?(dx) ?? 0xFF
            let hi = onPortRead?(dx &+ 1) ?? 0xFF
            ax = UInt16(lo) | (UInt16(hi) << 8)
        case 0xEE:
            onPortWrite?(dx, getReg8(0))
        case 0xEF:
            onPortWrite?(dx, UInt8(ax & 0xFF))
            onPortWrite?(dx &+ 1, UInt8(ax >> 8))

        // その他
        case 0x90: break // NOP
        case 0x98: // CBW
            ax = UInt16(bitPattern: Int16(Int8(bitPattern: getReg8(0))))
        case 0x99: // CWD
            dx = ax & 0x8000 != 0 ? 0xFFFF : 0
        case 0xF4:
            halted = true
        case 0xF5: cf = !cf
        case 0xF8: cf = false
        case 0xF9: cf = true
        case 0xFA: intFlag = false
        case 0xFB: intFlag = true
        case 0xFC: df = false
        case 0xFD: df = true
        case 0xD7: // XLAT
            let addr = bx &+ UInt16(getReg8(0))
            setReg8(0, read8(seg: segOverride ?? ds, off: addr))
        default:
            fail(String(format: "unimplemented opcode %02X at %04X:%04X", opcode, cs, ip &- 1))
        }
    }

    private func executeString(_ opcode: UInt8, segOverride: UInt16?, rep: UInt8?) {
        let width16 = opcode & 1 != 0
        let step: UInt16 = (width16 ? 2 : 1)
        let delta: UInt16 = df ? (0 &- step) : step
        let srcSeg = segOverride ?? ds
        func once() {
            switch opcode {
            case 0xA4: // MOVSB
                write8(seg: es, off: di, read8(seg: srcSeg, off: si))
                si &+= delta; di &+= delta
            case 0xA5: // MOVSW
                write16(seg: es, off: di, read16(seg: srcSeg, off: si))
                si &+= delta; di &+= delta
            case 0xA6: // CMPSB
                _ = alu(7, UInt32(read8(seg: srcSeg, off: si)),
                        UInt32(read8(seg: es, off: di)), width: 8)
                si &+= delta; di &+= delta
            case 0xA7: // CMPSW
                _ = alu(7, UInt32(read16(seg: srcSeg, off: si)),
                        UInt32(read16(seg: es, off: di)), width: 16)
                si &+= delta; di &+= delta
            case 0xAA: // STOSB
                write8(seg: es, off: di, getReg8(0))
                di &+= delta
            case 0xAB: // STOSW
                write16(seg: es, off: di, ax)
                di &+= delta
            case 0xAC: // LODSB
                setReg8(0, read8(seg: srcSeg, off: si))
                si &+= delta
            case 0xAD: // LODSW
                ax = read16(seg: srcSeg, off: si)
                si &+= delta
            case 0xAE: // SCASB
                _ = alu(7, UInt32(getReg8(0)), UInt32(read8(seg: es, off: di)), width: 8)
                di &+= delta
            default: // SCASW
                _ = alu(7, UInt32(ax), UInt32(read16(seg: es, off: di)), width: 16)
                di &+= delta
            }
        }
        if let rep = rep {
            while cx != 0 {
                once()
                cx &-= 1
                if opcode == 0xA6 || opcode == 0xA7 || opcode == 0xAE || opcode == 0xAF {
                    if rep == 0xF3 && !zf { break }  // REPE
                    if rep == 0xF2 && zf { break }   // REPNE
                }
            }
        } else {
            once()
        }
    }

    var registerDump: String {
        String(format: "AX=%04X BX=%04X CX=%04X DX=%04X SI=%04X DI=%04X BP=%04X SP=%04X\nCS=%04X DS=%04X ES=%04X SS=%04X IP=%04X FLAGS=%04X",
               ax, bx, cx, dx, si, di, bp, sp, cs, ds, es, ss, ip, flagsWord)
    }
}
