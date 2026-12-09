# 実装の設計

<!-- 今の構成に合わせて書く。コードを変えたら、この文書も直す。 -->

## フォルダの役割
- `Mock/`：見本として残すモック（触らない。本番からは使わない）
- `Config/`：Supabase の URL・キー・Web の場所（SupabaseConfig.swift）
- `Models/`：データの型（データベースの表と同じ形）
- `Services/`：データの読み書き（Supabase）、NFC、録音、端末に覚える値
- `ViewModels/`：画面の状態と操作（@Observable）
- `Views/`：画面。複数の画面で使う部品は `Views/Components/`

## 今の構成（ファイルと役割）
| ファイル | 役割 |
| --- | --- |
| `Config/SupabaseConfig.swift` | URL、anon キー、寄せ書きページの URL（デモ）|
| `Models/Models.swift` | AppGroup、GroupMessage、YosegakiCard、CardShape、CardColor、保存用の型 |
| `Services/SupabaseClient.swift` | REST の呼び出し（URLSession）、音声のアップロード |
| `Services/GroupService.swift` | グループ・メッセージ・寄せ書きの読み書き |
| `Services/LocalStore.swift` | 名前と、参加したグループ（端末の中）|
| `Services/NFCService.swift` | NFC に URL を書く・読む |
| `Services/VoiceRecorder.swift` | 音声の録音 |
| `ViewModels/AppViewModel.swift` | 名前、参加グループ |
| `ViewModels/GroupViewModel.swift` | グループの画面（メンバー、メッセージ、寄せ書き）|
| `ViewModels/WriteMessageViewModel.swift` | 文字・音声の送信 |
| `ViewModels/DecorateViewModel.swift` | かたち・色を選んで寄せ書きを作る |
| `ViewModels/NFCViewModel.swift` | NFC の書き込み・読み取りの状態 |

## データ（Supabase。表の定義は `docs/references/supabase-schema.sql`）
- groups：name、code（6文字）、created_by（作った人の名前）
- messages：group_id、author_name、kind（text／voice）、body、audio_url。同じ人は1つ（unique）
- cards：group_id（1グループに1つ）、title、shape（letter／card）、color。id は NFC の URL に使う
- 保存場所 `voices`（公開）：音声ファイル

## モックから本物へ置き換えた所
- ユーザー登録：パスワードなしの名前 → 端末の中に保存（LocalStore）
- グループ・コード参加・メッセージ：モックのデータ → Supabase
- 寄せ書きのデコ・「集まった！」：モック → cards の保存
- NFC：ボタンのまね → CoreNFC（URL を1つ書く。読むと Safari で開く）
- 音声：録音のまね → AVAudioRecorder ＋ Storage へのアップロード

## 残っている所（仮置き）
- ログインなし。別の端末では、参加したグループは見えない（端末の中に覚えるため）
- メンバーは「作った人＋メッセージを書いた人」から出す（メンバーの表はまだない）
- 寄せ書きのページの URL と、アプリの URL は、デモの値（SupabaseConfig.swift）
- Supabase の anon キーは、デモ用に誰でも読み書きできる設定（ログインは後で、メンターと相談）

## 必要なのにまだ入っていない設定（Xcode の画面で行う）
- Info：`NSMicrophoneUsageDescription`、`NFCReaderUsageDescription`
- Signing & Capabilities：Near Field Communication Tag Reading（NFC の読み取り）
- これが無いと、録音と NFC はアプリ内でエラーの表示になる（落ちない作り）

## ビルド状況
- `xcodebuild -scheme WedGilTeam -destination 'generic/platform=iOS Simulator' build`：成功（2026-12-02）
- 未確認：Supabase への接続、NFC、録音、画面の操作（チームが ▶︎ で確認する）
