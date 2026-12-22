# garmin-aid-notificator

Garmin Connect IQ アプリ。ランニング中に補給タイミングを通知します。

## 機能

- 次の補給ポイントまでの残り距離をリアルタイム表示
- 補給ポイントの通過済み・未通過をセグメントアーク（縁取り）で視覚的に表示
- 補給ポイント通過時にトーン・バイブレーション・全画面アラートで通知
- 補給ポイントの距離・品目は Garmin Connect アプリの App Settings から設定可能（最大 30 ポイント。入力順は問わず、距離 0 の枠は無視）
- 走行中に設定を変更した場合は、現在の距離より先の補給ポイントだけを通知
- 残り距離表示画面に次の補給ポイントの品目名を表示
- 補給通知アラートに品目名と "Take" を表示
- アクティビティ開始前は "AID Ready"、全ポイント通過後は "KEEP Going!!!" を表示
- ブラック・ホワイト背景に対応（デバイス設定に追従）

## 留意事項

| 項目 | 内容 |
|------|------|
| 補給ポイントの数 | 特に上限なし |
| GPS 未取得時 | 直前の値を表示し続ける |
| 推奨レイアウト | データフィールドのスロットを 1 つ使用する **1 Field** レイアウトを推奨。他のレイアウトでも動作するが、表示領域が狭くなる |

## 対応デバイス

- Forerunner 165

## プロジェクト構成

```
source/
├── AidNotificatorApp.mc    # アプリエントリーポイント
├── AidNotificatorView.mc   # データフィールドの表示・ロジック
├── AidAlertView.mc         # 補給通知の全画面アラート
└── AidStation.mc           # 補給ポイントのデータクラス（距離・品目）
resources/
├── drawables/
│   ├── icon_54x54_transparent.png    # ランチャーアイコン（54x54、透過PNG）
│   ├── icon_200x200_transparent.png  # 初期表示アイコン（200x200、透過PNG）
│   ├── AID_160x50_transparent_white.png   # AID テキスト画像・白文字（黒背景用）
│   ├── AID_160x50_transparent_black.png   # AID テキスト画像・黒文字（白背景用）
│   ├── KEEP_192x60_transparent_white.png  # KEEP テキスト画像・白文字（黒背景用）
│   └── KEEP_192x60_transparent_black.png  # KEEP テキスト画像・黒文字（白背景用）
├── store/
│   └── store_icon.png      # Connect IQ ストア申請用アイコン（512x512）
├── properties.xml          # App Settings のデフォルト値
├── settings.xml            # App Settings の UI 定義
└── resources.xml           # 文字列・画像リソース
credentials/                # 開発者キー（git 管理外）
├── developer_key.pem
└── developer_key.der
manifest.xml                # アプリ設定（種別・対応デバイス）
monkey.jungle               # 本番ビルド設定
monkey-debug.jungle         # シミュレーター・実機検証用ビルド設定
docs/
└── factory.md              # Factory 運用ルール（開発プロセス）
```

## 開発プロセス

AI エージェントが実装し、人間が「何を作るか」「これでいいか」「出すか」を判断する Software Factory として運用しています。Issue → PR → CI → 人間がマージ、の流れと変更区分（Low / Mid / One-way door）は [`docs/factory.md`](docs/factory.md) を参照してください。

## CI の前提

Connect IQ SDK はリポジトリに同梱せず（SDK の再配布は Connect IQ Developer Agreement で禁止されているため）、CI の実行時に [connect-iq-sdk-manager-cli](https://github.com/lindell/connect-iq-sdk-manager-cli)（v0.8.4 に固定）で Garmin から取得する。リポジトリの Settings に次を登録しておく。

| 種類 | 名前 | 内容 |
|------|------|------|
| Secrets | `GARMIN_USERNAME` | **CI 専用**の Garmin アカウントのユーザー名（ストア公開に使うアカウントとは分ける） |
| Secrets | `GARMIN_PASSWORD` | 同アカウントのパスワード |
| Variables | `GARMIN_AGREEMENT_HASH` | 人間が内容を確認した SDK ライセンス契約のハッシュ |

`GARMIN_AGREEMENT_HASH` は、手元で CI と同じ方法（Go が必要。例: `brew install go`）で CLI を導入して次を実行し、表示されるリンクから契約内容を確認したうえで `Current Hash` の値を登録する。Garmin が契約を改定するとハッシュが変わって CI が失敗するので、改定内容を確認してから値を更新する。

```bash
go install github.com/lindell/connect-iq-sdk-manager-cli@v0.8.4
"$(go env GOPATH)/bin/connect-iq-sdk-manager-cli" agreement view
```

フォークからの PR では Secrets が渡らないため、CI は失敗する。

## 開発環境

| ツール | バージョン | 用途 |
|--------|-----------|------|
| [Java（Temurin）](https://adoptium.net/) | 26.0.1 | Connect IQ SDK の実行 |
| [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/) | 9.1.0 | ビルド・シミュレーター |
| [OpenMTP](https://openmtp.ganeshrvel.com/) | 3.2.25 | macOS での実機転送（MTP） |
| [Claude Code](https://claude.ai/code) | 最新版 | AI 支援開発 |

Connect IQ SDK は SDK Manager からインストールする。SDK Manager 起動後、SDK 9.1.0 と `Forerunner 165` デバイスをインストールする。

## セットアップ

**1. SDK の bin ディレクトリを PATH に追加する**

```
$HOME/Library/Application Support/Garmin/ConnectIQ/Sdks/<sdk-version>/bin
```

`<sdk-version>` は SDK Manager でインストールしたバージョン名（例: `connectiq-sdk-mac-9.1.0-2026-03-09-6a872a80b`）。

**2. 開発者キーを生成する**

```bash
mkdir -p credentials
openssl genrsa -out credentials/developer_key.pem 4096
openssl pkcs8 -topk8 -inform PEM -outform DER -in credentials/developer_key.pem -out credentials/developer_key.der -nocrypt
```

**3. git フックを有効にする**

```bash
git config core.hooksPath .githooks
```

`credentials/` 配下のファイルを誤ってコミットしないための pre-commit フックが有効になります。

**4. Claude Code の設定をする**

このプロジェクトは Claude Code での開発を想定しており、`.claude/settings.json` にプロジェクト共通の権限設定が含まれています。個人環境に依存する設定は `.claude/settings.local.json`（git 管理外）に記述します。

## ビルド

**本番ビルド**（App Settings から補給ポイントを読み込む）

```bash
mkdir -p output
monkeyc -f monkey.jungle -o output/aid-notificator.prg -d fr165 -y credentials/developer_key.der
```

**シミュレーター・実機検証用ビルド**（補給ポイントを 0.3 / 0.5 / 0.9 km にハードコード）

```bash
mkdir -p output
monkeyc -f monkey-debug.jungle -o output/aid-notificator.prg -d fr165 -y credentials/developer_key.der
```

## シミュレーターでのテスト

**1. シミュレーターを起動する**

```bash
connectiq &
```

**2. アプリをシミュレーターに転送する**

```bash
monkeydo output/aid-notificator.prg fr165
```

シミュレーター上でデータフィールドが表示されます。表示レイアウトは **Data Fields → Layout** から変更できます。このアプリは **1 Field** を推奨します。

**3. アクティビティデータをシミュレートする**

距離などのアクティビティデータを動かすには、**Simulation → Activity Data** を開き、**Start** ボタンをクリックします。Data Source が **Data Simulation** になっていることを確認してください。

**4. 全画面アラートを有効にする**

シミュレーターのデフォルトでは DataFieldAlert が無効になっています。**Settings → Data Fields → Enable Alert** にチェックを入れてください。

**5. トーン・バイブレーションをテストする**

**Settings → Tones / Vibrate** のチェック状態を切り替えることで、デバイス設定のオン/オフをシミュレートできます。

**6. App Settings を変更する（本番ビルドのみ）**

本番ビルド（`monkey.jungle`）を使用した場合のみ、**Settings → App Settings** から補給ポイントの距離・品目を変更できます。設定変更はアプリに即座に反映されます。

## 実機へのインストール

**1. デバイスを USB 接続し、MTP モードに切り替える**

FR165 で **設定 → システム → USB モード → Garmin（MTP）** を選択する。

**2. `.prg` ファイルをビルドする**

```bash
mkdir -p output
monkeyc -f monkey.jungle -o output/aid-notificator.prg -d fr165 -y credentials/developer_key.der
```

**3. OpenMTP でファイルを転送する**

1. OpenMTP を起動する
2. 左パネル（Mac 側）で `output/` ディレクトリを開く
3. 右パネル（デバイス側）で `GARMIN/Apps/` を開く（表示されない場合はリフレッシュボタンをクリック）
4. `aid-notificator.prg` を右パネルの `GARMIN/Apps/` にコピーする

**4. デバイスを切断してアプリを追加する**

ケーブルを抜いた後、FR165 でランニングアクティビティのデータフィールドスロットに「Aid Notificator」を追加する。
