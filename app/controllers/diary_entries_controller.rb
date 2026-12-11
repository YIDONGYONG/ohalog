# ひとこと日記: 今日の分を書く・書かない、一覧、直す、消す
class DiaryEntriesController < ApplicationController
  before_action :set_entry, only: %i[edit update destroy]

  def index
    @entries = current_user.diary_entries.newest_first
  end

  # 今日の分を残す。二度押しや別の画面から送っても、1日1件のまま上書きする
  def create
    entry = current_user.diary_entries.find_or_initialize_by(written_on: Date.current)
    saved = entry.update(entry_params)

    respond_to do |format|
      # 空白だけのときは保存せず、入力欄をそのまま出し直す
      format.turbo_stream { render turbo_stream: turbo_stream.replace("diary_prompt", partial: "diary_entries/prompt", locals: { saved: saved }) }
      format.html { redirect_back fallback_location: root_path, status: :see_other, notice: (t("diary.saved") if saved) }
    end
  end

  def skip
    current_user.update_columns(diary_skipped_on: Date.current)

    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.replace("diary_prompt", partial: "diary_entries/prompt") }
      format.html { redirect_back fallback_location: root_path, status: :see_other }
    end
  end

  def edit; end

  def update
    if @entry.update(entry_params)
      redirect_to diary_entries_path, status: :see_other, notice: t("diary.saved")
    else
      @entry.restore_attributes
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @entry.destroy
    redirect_to diary_entries_path, status: :see_other
  end

  private

  # 他の人の日記は読めない（current_user の中からだけ探す）
  def set_entry
    @entry = current_user.diary_entries.find(params[:id])
  end

  def entry_params = params.require(:diary_entry).permit(:body)
end
