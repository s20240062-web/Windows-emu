import Foundation

/// IBM PC 互換機の骨格。CPU + テキスト画面 + BIOS 割り込みフック。
/// 将来ここに VGA / キーボード / ディスク（ATA・フロッピー）/ PIT / PIC を足す。
final class IBMPC {
    let cpu = CPU8086()
    static let cols = 80
    static let rows = 25
    private(set) var screen = [UInt8](repeating: 0x20, count: cols * rows)
    private var cursorX = 0
    private var cursorY = 0
    private(set) var log: [String] = []

    init() {
        cpu.onInterrupt = { [weak self] number, cpu in
            guard let self = self else { return false }
            return self.handleInterrupt(number, cpu: cpu)
        }
        cpu.onPortRead = { _ in 0xFF }
        cpu.onPortWrite = { _, _ in }
    }

    var screenText: String {
        var lines: [String] = []
        for y in 0..<Self.rows {
            var line = ""
            for x in 0..<Self.cols {
                let c = screen[y * Self.cols + x]
                line.append(c >= 0x20 && c < 0x7F ? Character(UnicodeScalar(c)) : " ")
            }
            lines.append(line.trimmingCharacters(in: .whitespaces))
        }
        while lines.last?.isEmpty == true { lines.removeLast() }
        return lines.joined(separator: "\n")
    }

    func clearScreen() {
        screen = [UInt8](repeating: 0x20, count: Self.cols * Self.rows)
        cursorX = 0
        cursorY = 0
    }

    func putChar(_ c: UInt8) {
        switch c {
        case 0x0D:
            cursorX = 0
        case 0x0A:
            cursorX = 0
            cursorY += 1
        case 0x08:
            if cursorX > 0 { cursorX -= 1 }
        case 0x09:
            cursorX = (cursorX + 8) & ~7
        default:
            if cursorX >= Self.cols {
                cursorX = 0
                cursorY += 1
            }
            if cursorY < Self.rows {
                screen[cursorY * Self.cols + cursorX] = c
            }
            cursorX += 1
        }
        if cursorY >= Self.rows {
            // 1行スクロール
            screen.removeFirst(Self.cols)
            screen.append(contentsOf: [UInt8](repeating: 0x20, count: Self.cols))
            cursorY = Self.rows - 1
        }
    }

    /// BIOS 割り込みの HLE（高レベルエミュレーション）。
    /// 本物の BIOS ROM を積むまでの仮実装。
    private func handleInterrupt(_ number: UInt8, cpu: CPU8086) -> Bool {
        switch number {
        case 0x10: // ビデオ
            let ah = cpu.getReg8(4)
            switch ah {
            case 0x00: // モード設定 = 画面クリア
                clearScreen()
            case 0x0E: // テレタイプ出力
                putChar(cpu.getReg8(0))
            case 0x02: // カーソル位置設定 DH=row DL=col
                cursorY = min(Int(cpu.getReg8(6)), Self.rows - 1)
                cursorX = min(Int(cpu.getReg8(2)), Self.cols - 1)
            case 0x03: // カーソル位置取得
                cpu.setReg8(6, UInt8(cursorY))
                cpu.setReg8(2, UInt8(cursorX))
            case 0x0F: // 現在のモード取得
                cpu.setReg8(4, UInt8(Self.cols))
                cpu.setReg8(0, 0x03)
                cpu.setReg8(7, 0)
            default:
                log.append(String(format: "INT 10h AH=%02X unimplemented", ah))
            }
            return true
        case 0x16: // キーボード（今はキーなし）
            let ah = cpu.getReg8(4)
            if ah == 0x01 {
                cpu.zf = true // キーなし
            }
            return true
        case 0x19: // ブートストラップ
            log.append("INT 19h: reboot requested")
            cpu.halted = true
            return true
        case 0x1A: // 時刻
            cpu.cx = 0
            cpu.dx = 0
            cpu.setReg8(0, 0)
            return true
        default:
            log.append(String(format: "INT %02Xh unimplemented", number))
            return true
        }
    }

    /// ブートセクタ形式のテスト ROM を 0x7C00 に置いて実行する。
    /// INT 10h テレタイプで文字列を表示して HLT する。
    func runTestROM() {
        cpu.memory = [UInt8](repeating: 0, count: 1 << 20)
        clearScreen()
        log = []
        //   mov si, msg
        // loop: lodsb / test al,al / jz done / mov ah,0Eh / int 10h / jmp loop
        // done: hlt
        // msg: "Hello, 8086!\r\nWindows-emu core OK\r\n",0
        var code: [UInt8] = [
            0xBE, 0x11, 0x7C,       // mov si, 0x7C11
            0xAC,                   // loop: lodsb
            0x84, 0xC0,             // test al, al
            0x74, 0x06,             // jz done
            0xB4, 0x0E,             // mov ah, 0x0E
            0xCD, 0x10,             // int 0x10
            0xEB, 0xF5,             // jmp loop
            0xF4,                   // done: hlt
            0xEB, 0xFD,             // jmp done
        ]
        code.append(contentsOf: Array("Hello, 8086!\r\nWindows-emu core OK\r\n".utf8))
        code.append(0)
        cpu.loadBytes(at: 0x7C00, code)
        cpu.reset()
        cpu.cs = 0
        cpu.ds = 0
        cpu.es = 0
        cpu.ss = 0
        cpu.sp = 0x7C00
        cpu.ip = 0x7C00
        cpu.run(maxSteps: 100_000)
    }
}
