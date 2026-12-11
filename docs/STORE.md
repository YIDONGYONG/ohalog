# Google Play の掲載内容（そのまま貼り付けて使う）

## 日本語

### アプリ名（30文字まで）
コツログ｜小さく始める習慣アプリ

### 簡単な説明（80文字まで）
深呼吸1回から始める習慣づくり。休んでも記録は消えず、責めません。

### 詳しい説明（4000文字まで）
```
続かなかったのは、意志が弱いからではありません。最初の一歩が大きすぎただけです。

コツログは、深呼吸1回、背伸び1回のような小さな一歩から始める習慣アプリです。

■ ひと押しで始められる
むずかしい設定はありません。選んだその場で、今日の一歩ができます。

■ 休んでも、責めない
休んだ日があっても、積み上げた記録は消えません。赤い警告も出ません。

■ できたら、少しだけ増やす
次の段階に進むかどうかは、あなたが決めます。

■ 続いたことが目に見える
できた日はカレンダーに残ります。記録は画像にしてシェアできます。

■ 無料でできること
・習慣を3つまで登録
・毎日の記録、カレンダー、バッジ
・朝の通知

■ プレミアム（月額600円／年額4,800円）
・習慣を30個まで追加
・AIが目標を小さな段階に分けてくれる（毎月30回）
・AIが1週間をやさしくふりかえる

定期購入は、解約するまで自動で更新されます。解約は Google Play の「定期購入」からいつでもできます。
```

## English

### App name (max 30)
KotsuLog: Tiny Habit Tracker

### Short description (max 80)
Start with one deep breath. Miss a day and nothing is lost. No guilt.

### Full description (max 4000)
```
You didn't quit because you lack willpower. The first step was just too big.

KotsuLog is a habit app that starts tiny: one deep breath, one stretch.

- Start with one tap. No setup.
- No guilt. A day off never erases what you've built.
- Level up only when you decide to.
- See your progress on a calendar and share it as an image.

Free
- Up to 3 habits
- Daily records, calendar and badges
- Morning reminder

Premium (monthly or yearly)
- Up to 30 habits
- AI splits your goal into small steps (30 a month)
- A gentle AI review of your week

Subscriptions renew automatically until cancelled. You can cancel any time in Google Play.
```

## 画像
- スクリーンショット（720×1280）: `docs/images/store/` の3枚。掲載は2枚以上必要
- 別に必要なもの: フィーチャーグラフィック（1024×500）。まだ作っていない
- アイコン（512×512）: `public/icon.png`

## 公開前に必ず確認する
- AI の鍵（`ANTHROPIC_API_KEY`）を設定していないなら、説明の AI の2行を消す
- 通知の鍵を設定していないなら、「朝の通知」の行を消す（設定方法は `docs/SETUP.md`）
- Play Console に定期購入（`premium_monthly` / `premium_yearly`）を作り、金額を説明文とそろえる
- プライバシーポリシーの URL: https://ohalog.onrender.com/privacy
- アカウント削除の URL（データ セーフティに入力）: https://ohalog.onrender.com/account_deletion
  - 問い合わせ先は `config/application.rb` の値。変えるときは環境変数 `CONTACT_EMAIL` を設定する
  - **有料の販売を始める前に必須**: Render の環境変数 `SELLER_NAME`（氏名）・`SELLER_ADDRESS`（住所）・`SELLER_PHONE`（電話番号）を設定する。`/seller`（特定商取引法に基づく表記）に表示される。このリポジトリは公開なので、コードには書かない
  - **メール送信**（お問い合わせ・パスワードの再設定）: Render の環境変数 `SMTP_USERNAME`（Gmail アドレス）と `SMTP_PASSWORD`（Google の「アプリ パスワード」）を設定する。Render の無料プランは SMTP の送信を止めているので、有料プランが必要。未設定の間は、画面でメールアドレスを案内する
  - **7日間の無料体験**: Play Console で、月額と年額の定期購入それぞれに「無料トライアル 7日」の特典（新規ユーザー向け）を作る。**作る前に公開すると、画面は「無料」と言うのにすぐ課金される**
  - **運営者の数字**: Render の環境変数 `STATS_PASSWORD`（長いランダムなパスワード）を設定すると、`/stats` で登録数・再訪の割合・有料会員が見られる（ユーザー名は何でもよい）
- 無料の人に広告を出すようにした場合は、説明と「広告を含む」の申告を直す
- 英語のスクリーンショットは、英語表示にして撮り直す
