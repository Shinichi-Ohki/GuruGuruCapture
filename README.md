# 🌀 GuruGuruCapture

> マウスをぐるぐるするだけでスクショ撮れるやつ。

---

## Inspiration

このアプリは [ナル先生](https://x.com/GOROman) さんの「クルクルミラクル」のアイデアに触発されて作成しました。

> マウスカーソルをクルクルすると、その範囲をAIが要約してくれるやつを作った。
> — [@GOROman](https://x.com/GOROman/status/2009250960867041584)

---

## なにこれ？

マウスをくるくる回すと、その軌跡の範囲を自動検出して
**調整可能なキャプチャUIを出してくれる** macOS常駐アプリ！

`Cmd+Shift+4` を毎回押すのダルくない？って人向け。

```
ぐるぐる🌀 → 全画面オーバーレイ表示 → ハンドルで範囲調整 → Enter で確定 → 保存！
```

---

## 動作環境

- macOS 13 Ventura 以降

---

## インストール

### リリース版を使う場合
1. [Releases](https://github.com/Shinichi-Ohki/GuruGuruCapture/releases) から `GuruGuruCapture.zip` をダウンロードして解凍
2. ターミナルで隔離属性を解除：
   ```bash
   xattr -rc /path/to/GuruGuruCapture.app
   ```
3. アプリケーションフォルダにコピー
4. 起動

### ソースからビルドする場合

> Swift 5.9 以降（Xcode Command Line Tools でOK）が必要です。

```bash
# リポジトリをクローン
git clone git@github.com:Shinichi-Ohki/GuruGuruCapture.git
cd GuruGuruCapture

# ビルドして GuruGuruCapture.app を作成
scripts/build-app.sh

# 起動（アプリケーションフォルダにコピーしてもOK）
open GuruGuruCapture.app
```

メニューバーに 🌀 が出たら起動成功！

---

## ダウンロードしたファイルの検証方法

v1.4.3 以降のリリースは immutable release として公開しています。公開した時点で添付ファイルとタグが固定され、GitHub が release attestation（タグ・コミット・添付ファイルの sha256 を記録した署名付きの証明）を自動で作ります。checksum ファイルを自分で取っておかなくても、[GitHub CLI](https://cli.github.com/)（`gh`）で検証できます。

```bash
# リリースが immutable で、attestation が付いていることを確認
gh release verify v1.4.3 -R Shinichi-Ohki/GuruGuruCapture

# ダウンロードした zip が、そのリリースの添付ファイルと完全に同じかを確認
gh release verify-asset v1.4.3 ~/Downloads/GuruGuruCapture.zip -R Shinichi-Ohki/GuruGuruCapture
```

`v1.4.3` の部分は、ダウンロードしたリリースのタグに置き換えてください。ファイルが1バイトでも違えば `verify-asset` は失敗します。

注意点:

- 配布物は GitHub Actions ではなく手元の Mac でビルドしています。そのため build provenance attestation（どのワークフローがどのソースからビルドしたかの証明）は付いていません。`gh attestation verify` での検証には対応しておらず、使えるのは上の release attestation による検証だけです。
- GitHub が自動で付ける「Source code (zip)」「Source code (tar.gz)」は、ダウンロードのたびに作られるファイルなので `verify-asset` の対象外です。
- 検証でわかるのは「このリポジトリのリリースとして公開されたファイルそのものか（出所と改ざんの有無）」だけです。ファイルの中身が安全であることを保証するものではありません。
- v1.4.2 以前のリリースは immutable ではないため、attestation がなく検証できません。

---

## 初回起動時の権限設定

2つの権限が必要。どっちも許可しないと動かないから注意！

### 1. アクセシビリティ（必須）
グローバルなマウス監視に必要。

```
システム設定 → プライバシーとセキュリティ → アクセシビリティ
→ GuruGuruCapture をオンにする
```

### 2. 画面収録（必須）
キャプチャに必要。macOS 14以降は初回起動時に自動でダイアログが出る。

```
システム設定 → プライバシーとセキュリティ → 画面収録
→ GuruGuruCapture をオンにする
```

---

## 使い方

### Step 1: ぐるぐる
マウスカーソルをキャプチャしたい範囲でくるくる回す（約1周半で発動）。

### Step 2: 範囲調整
全画面が暗くなって、軌跡のバウンディングBoxが選択範囲として表示される。

| 操作 | 動作 |
|------|------|
| 🔵 ハンドルをドラッグ | 四隅・四辺のリサイズ |
| 内側をドラッグ | 選択範囲を移動 |
| `Enter` or ダブルクリック | **確定してキャプチャ！**（カーソルなし） |
| `Shift` + 確定 | **カーソル付きでキャプチャ！** |
| `Command` + 確定 | **OCR / QRデコード！** テキストを認識、またはQRコード・バーコードをデコードしてクリップボードにコピー |
| `Esc` or 右クリック | キャンセル |

### Step 3: 保存
- 📋 **クリップボード**にコピー（そのままペーストできる）
- 🖥️ 指定したフォルダに `GuruGuru_yyyyMMdd_HHmmss.png` で保存

### OCR・QRモード
範囲選択後に `Command` + 確定（ダブルクリック or Enter）で認識モード。
**QRコード・バーコード**（EAN、Code128、Aztec、PDF417など）が含まれていればデコードした文字列を、なければ**テキストOCR**の結果をクリップボードにコピーします。
画像の保存は行いません。

**完全オフラインで動作** — AppleのVision frameworkを使っているため、インターネット接続不要でデータが外部に送信されることもありません。

---

## 設定

メニューバーの 🌀 をクリック → 「設定...」で設定画面を開けます。

### 保存先タブ
- **ファイル + クリップボード** - 両方に保存（デフォルト）
- **ファイルのみ** - ファイルだけに保存
- **クリップボードのみ** - クリップボードだけにコピー

### 保存フォルダ
デフォルトはデスクトップ。任意のフォルダを指定可能。

### 検出感度タブ
ぐるぐる検出のパラメータを調整できます。値を大きくすると検出が厳しく、小さくすると敏感になります。

| パラメータ | 説明 | デフォルト |
|-----------|------|----------|
| 検出時間 | マウスの軌跡を判定する時間窓（秒） | 1.4 |
| 最小ポイント数 | 検出に必要な最小ポイント数 | 25 |
| 必要回転数 | 検出に必要な回転数（1.5 = 1周半） | 1.5 |
| 最小半径 | 検出に必要な最小回転半径（px） | 30 |
| クールダウン | 連続検出を防ぐクールダウン時間（秒） | 2.5 |

- **誤爆しまくる** → 最小半径を上げる
- **反応しない** → 必要回転数を下げる

---

## ログイン時に自動起動

```bash
# アプリをアプリケーションフォルダにコピー
cp -r GuruGuruCapture.app /Applications/

# システム設定 → 一般 → ログイン項目 から追加
```

---

## トラブルシューティング

**マウスぐるぐるしても反応しない**
→ アクセシビリティ権限を確認。権限付与後はアプリを再起動してね。

**キャプチャ画像が真っ黒になる**
→ 画面収録権限を確認。

**誤爆しすぎる**
→ 設定の「検出感度」タブで最小半径を50くらいに上げてみて。

---

## 開発

### ビルドとアプリバンドル作成

```bash
scripts/build-app.sh
```

`swift build -c release` でビルドし、`AppBundle/` の `Info.plist` とアイコンを使って `GuruGuruCapture.app` を組み立て、アドホック署名します。

### バージョン

バージョン番号は `AppBundle/Info.plist` の `CFBundleShortVersionString` / `CFBundleVersion` で管理しています。設定画面の右下に表示されます。

### 配布用 zip

```bash
scripts/build-app.sh --zip GuruGuruCapture.zip
```

拡張属性（`._*` ファイル）を含まない zip を作り、展開後の署名まで確認します。

### リリース手順

リポジトリの設定で release immutability を有効にしてある前提です。公開後は添付ファイルを追加も差し替えもできないため、draft の段階で全部そろえてから公開します。

```bash
# 1. AppBundle/Info.plist のバージョンを上げてコミットし、main に push しておく

# 2. ビルドして draft リリースを作り、添付ファイルの名前・サイズ・sha256 を照合する
scripts/release.sh draft v1.4.3 notes.md   # notes.md を省くとリリースノートを自動生成

# 3. GitHub 上で draft を確認してから公開する（公開後に gh release verify / verify-asset も実行）
scripts/release.sh publish v1.4.3
```

`DRY_RUN=1 scripts/release.sh draft v1.4.3` とすると、GitHub には何も作らずに事前チェックとビルドだけを行います。タグは draft を公開した時点で、draft 作成時の HEAD のコミットに作られます。

---

## ライセンス

MIT License — 好きに使ってどうぞ。

---

*Made with 🌀*
