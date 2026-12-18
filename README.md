# Windows-emu

Windows 11 風に色々できる iPhone / iPad アプリ（Swift / SwiftUI）。
IPA は GitHub Actions でビルドする。仕様は [SPEC.md](SPEC.md)。

リポジトリ: https://github.com/s20240062-web/Windows-emu

## 現状（v3: 作り直し第一段階）

- 起動画面 → ログイン画面 → Windows 11 風デスクトップ
- タスクバー（中央アイコン、検索、システムトレイ、時計）
- スタートメニュー（ピン留め、電源メニュー）
- カレンダー、クイック設定のフライアウト
- ウィンドウ操作: ドラッグ移動、リサイズ、最大化、最小化、
  複数同時、画面端スナップ
- **Microsoft Edge: 本物の Web が使える**（WKWebView、タブ、アドレスバー、
  戻る／進む／再読み込み、検索）
- エクスプローラー: アプリの Documents を実ファイル表示（第一段階）
- 他のアプリは準備中表示。次段階で実装する
- シャットダウン／再起動／スリープ演出

旧 8086 エミュレータコアは削除済み。

## ビルド

`.github/workflows/build.yml` により main への push で署名なし IPA が
ビルドされ、Release に公開される。
