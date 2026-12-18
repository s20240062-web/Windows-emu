# Windows-emu

iPhone / iPad 向け Windows エミュレータ（Swift / SwiftUI、IPA は GitHub Actions でビルド）。
エミュレータ本体を一から自作する方針（2026-12-18 決定）。

リポジトリ: https://github.com/s20240062-web/Windows-emu

## 方針

- 8086 リアルモードから自作し、FreeDOS 起動 → VGA → Windows 3.1 / 95 世代を目指す
- 全部 Swift、インタプリタ方式なので iOS の JIT 制限に触れない
- Windows 本体のボタン・アイコン等の素材は不要。ゲスト OS 自身がディスクイメージから
  描画するもので、エミュレータが用意するのは CPU / メモリ / 画面 / 入力 / ディスクだけ
- ホスト側 UI（VM ライブラリ等）の装飾に使う場合の素材候補は下記

## 現状

- `Sources/CPU8086.swift` — 8086 コア（1MB メモリ、ModRM、主要命令、文字列命令、
  シフト、乗除算、IN/OUT フック、割り込みフック）。286 以降は未実装で遭遇時に停止
- `Sources/PC.swift` — IBM PC 骨格（80x25 テキスト画面、INT 10h/16h/19h/1Ah の
  BIOS HLE、ブートセクタ形式テスト ROM）
- `Sources/DesktopView.swift` — Windows 95 風デスクトップ・シェル（起動直後の画面。
  アイコン、ドラッグできるウィンドウ、タスクバー、スタートメニュー、メモ帳等）。
  エミュレータコアは「Windows-emu」ウィンドウからテスト ROM 実行で確認できる
- `Sources/ContentView.swift` — VM ライブラリ、ディスク取り込み（旧画面）
- `build.yml` — XcodeGen → 署名なしビルド → IPA → Release（Relic Keep と同じ方式）

Swift はローカル未コンパイル（VM にツールチェーンなし）。確認は GitHub ビルド。

## ロードマップ

1. 8086 コア + テキスト画面 + テスト ROM ← 今ここ
2. ブートセクタ読み込み（フロッピー / HDD イメージ）+ INT 13h ディスク BIOS
3. キーボード入力（INT 16h 実装、ソフトウェアキーボード）
4. FreeDOS 起動
5. VGA グラフィックス（モード 13h、パレット）
6. 286/386 拡張（プロテクトモード）→ Windows 3.1 / 95

## ホスト UI 用素材候補（ライセンス確認済み）

- Chicago95（Win95 風アイコン・テーマ、GPL-3.0+/MIT）: https://github.com/grassmunk/Chicago95
- Fluent UI System Icons（Microsoft 公式、MIT）: https://github.com/microsoft/fluentui-system-icons
- ReactOS（Win 互換 OS のアイコン類、GPL-2.0）: https://github.com/reactos/reactos
- 98.css / XP.css（ボタン等の UI 再現 CSS、MIT。SwiftUI 移植の参考に）

Microsoft 本物のアイコン・壁紙の再配布は不可なので使わない。

## ビルド

`build.yml` を `.github/workflows/build.yml` に置くと、main への push で
署名なし IPA がビルドされ、Release に公開される。
Muse の GitHub App には workflows 権限がないため、このファイルだけは
GitHub の Web UI から配置する必要がある。
