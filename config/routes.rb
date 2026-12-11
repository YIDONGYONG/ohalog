Rails.application.routes.draw do
  # ヘルスチェック（ログイン不要・DBに触れない）。Render の Health Check Path とスリープ対策の ping 先に使う
  get "up", to: "rails/health#show", as: :rails_health_check
  root "static_pages#top"
  resources :users, only: %i[new create]
  resources :visions, except: :show do
    # 達成のチェック / 取り消し / 最優先の切り替え
    member do
      patch :achieve
      patch :reopen
      patch :prioritize
    end
  end
  # 数値の目標とペースライン
  resources :smart_goals do
    resources :progress_logs, only: %i[create destroy]
  end
  # 「やってみた」の記録(タイマー完了・途中でやめた・ワンタップ完了)。Turbo Stream で画面を更新する
  resources :activity_logs, only: :create
  resources :weekly_reviews, only: [] do
    member do
      post :acknowledge
      post :accept
      post :decline
    end
  end
  # ひとこと日記
  resources :diary_entries, only: %i[index create edit update destroy] do
    post :skip, on: :collection
  end
  # 自分のルーティン（基本の4つとは別）
  resources :custom_routines, except: %i[index show] do
    member do
      post :check
      delete :uncheck
      patch :move
      patch :step
      # 水の習慣: 飲んだ杯数
      patch :cups
      # AI で小さな段階に分ける
      post :ai_steps, to: "ai_steps#create"
    end
  end
  resources :routines, only: %i[index create] do
    member do
      post :complete
      post :miss
    end
  end
  # SMART の質問で目標を作る
  resources :habit_plans, only: %i[new create show edit update] do
    # 8段階（まとめて作る / 1段階ずつ直す）
    resources :levels, only: %i[create edit update], controller: "habit_levels", param: :level_number
  end
  # 目標設定（人気の習慣から選ぶ）
  resource :goal, only: %i[new create]
  # 質問3つの目標設定
  resource :tiny_goal, only: %i[new create]
  # 出席（ホーム右上の稲妻）
  resource :attendance, only: :create
  # 今日の気分
  resource :mood_check, only: :create
  # 画面の言語の切り替え
  resource :locale, only: :update
  # プロフィール（ログアウトはここから）
  resource :profile, only: :show
  # 有料プランの案内と、購入の受け取り
  resource :premium, only: %i[show create], controller: "premiums"
  # 朝の通知: 起きる時間の設定(update)・端末の登録/解除・外部の定期実行からの呼び出し(create)
  resource :coach, only: :show
  resource :reminder, only: %i[create update]
  resources :push_subscriptions, only: :create do
    delete :destroy, on: :collection
  end
  # アカウント削除（確認画面 → 削除）
  resource :account, only: %i[show destroy]
  # プライバシーポリシー（ログイン不要）
  get "privacy", to: "privacy#show"
  resource :inquiry, only: %i[new create] # お問い合わせ
  resources :password_resets, only: %i[new create edit update], param: :token # パスワードを忘れたとき
  get "stats", to: "stats#show" # 運営者だけが見る数字（STATS_PASSWORD を設定したときだけ開く）
  get "seller", to: "sellers#show" # 特定商取引法に基づく表記（ログイン不要）
  get "account_deletion", to: "account_deletions#show" # ストアに登録する、ログイン不要の削除方法の案内
  # 月間の振り返り（?month=YYYY-MM）
  resource :monthly_report, only: :show
  # 先週のふりかえり（プレミアム）
  resource :weekly_insight, only: :show
  # ホーム画面に追加・ストア配信（TWA）用のマニフェスト
  get "manifest", to: "rails/pwa#manifest", as: :pwa_manifest, defaults: { format: :json }
  get "login", to: "user_sessions#new"
  post "login", to: "user_sessions#create"
  delete "logout", to: "user_sessions#destroy"
  # Google でログイン（開始は POST。戻り先の URL は Google Cloud に登録する）
  post "auth/google", to: "google_sessions#create", as: :google_session
  get "auth/google/callback", to: "google_sessions#callback", as: :google_callback
  # 登録せずに試せるゲストログイン
  post "guest_login", to: "guest_sessions#create"
end
