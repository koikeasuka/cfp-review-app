require 'js'

class App < Funicular::Component
  include ProposalBody
  include Signin
  include Index
  include Show
  include TagsView
  include StatesView

  def initialize_state
    @session = Session.new
    location_hash = JS.global[:location][:hash].to_s
    @config = SheetConfig.read(local_storage, Permalink.sheet_id(location_hash))
    @spreadsheet = Spreadsheet.new(@session, @config)
    @proposals = @spreadsheet.proposals
    @ratings = @spreadsheet.ratings
    @comments = @spreadsheet.comments
    @tags = @spreadsheet.tags
    @states = @spreadsheet.states
    @mails = @spreadsheet.mails
    @table = TableState.new(local_storage)
    @drafts = CommentDrafts.new(local_storage, @config)
    {
      phase: 'signin', message: '', index: 0, editing: '',
      score: '', busy: false, toast: '', table_revision: 0, tag_edit: 0,
      prism_ready: false, anonymous: true,
    }
  end

  def component_mounted
    boot = JS.document.querySelector('.boot')
    boot[:style][:display] = 'none' unless boot.nil?
    if JS.global[:CFP_CLIENT_ID].to_s.empty?
      patch(phase: 'setup')
    elsif @config.missing?
      patch(phase: 'nosheet')
    end
    JS.global.addEventListener('hashchange') { |_e| on_hashchange }
    JS.global.addEventListener('prism-ready') { |_e| patch(prism_ready: true) }
  end

  # 再描画は入力中の値を保持する（＝提案を切り替えても前の入力が残る）。
  # 描画後に呼ばれるフックで、コメント欄をその提案の下書きに合わせ、
  # 表示対象が変わったときは点数欄も保存済みの値に合わせる。
  def component_updated(*_a)
    return unless state[:phase] == 'detail'

    proposal = current
    return if proposal.nil?

    restore_draft(proposal.row)
    return if @synced_row == proposal.row

    score = score_el
    return if score.nil?

    @synced_row = proposal.row
    rating = @ratings.by_current_user_for(proposal.row)
    score[:value] = rating.nil? ? '' : rating.score
  end

  def restore_draft(row)
    element = comment_el
    return if element.nil?

    draft = @drafts.read(row)
    element[:value] = draft unless element[:value].to_s == draft
  end

  def sign_in(*_a)
    return if state[:busy]

    patch(busy: true, message: '')
    JS.global.cfpSignIn do |token|
      # JS から Ruby のブロックが呼ばれている文脈で、この中では fetch できない。
      # トークンを受け取るだけにして、読み込みは setTimeout に逃がす。
      @session.token = token
      JS.global.setTimeout(0) { after_sign_in }
    end
  end

  def after_sign_in
    guard('サインイン') do
      if @session.signed_in?
        load_all
      else
        patch(busy: false, message: 'サインインできませんでした。もう一度お試しください。')
      end
    end
  end

  def load_all
    patch(phase: 'loading', busy: true, message: '')
    @session.identify
    unless @session.identified?
      return fail_with('メールアドレスの権限が許可されていません。サインインし直して、同意画面で項目にチェックを入れてください。')
    end

    @synced_row = nil
    @spreadsheet.batch_fetch
    patch(phase: 'list', busy: false, index: 0)
    follow_permalink
  rescue Spreadsheet::Error => error
    fail_with("シートを読めませんでした (#{error.status}) #{error.message}")
  end

  def fail_with(message) = patch(phase: 'error', busy: false, message: message)
  def visible_proposals = @table.apply(@proposals, @ratings, @tags, @states)
  def current = visible_proposals[state[:index]]

  def sort_by_column(key)
    @table.sort_by(key)
    redraw_table
  end

  def reset_sort(*_a)
    @table.reset
    redraw_table
  end

  def on_filter_speaker(*_a)
    @table.speaker = input_value('.f-speaker')
    redraw_table
  end

  def on_filter_title(*_a)
    @table.title = input_value('.f-title')
    redraw_table
  end

  # 匿名にするときは、見えなくなる発表者名の絞り込みと並べ替えを外す
  def toggle_anonymous(*_a)
    @table.speaker = ''
    @table.reset if @table.sort == 'speaker'
    patch(anonymous: !state[:anonymous])
  end

  def anonymous? = state[:anonymous]

  def on_filter_tag(*_a)
    @table.tag = input_value('.f-tag')
    redraw_table
  end

  def open_mail(*_event) = guard('文面の読み込み') { do_open_mail }

  def do_open_mail
    @mails.fetch
    patch(phase: 'mail', toast: '')
  rescue Spreadsheet::Error => error
    flash("文面を読めませんでした (#{error.status}) #{error.message}")
  end

  def on_filter_state(*_event)
    @table.state = input_value('.f-state')
    redraw_table
  end

  # 値は TableState が持ち、state で再描画する
  def redraw_table = patch(table_revision: state[:table_revision] + 1)

  def input_value(selector)
    element = JS.document.querySelector(selector)
    element.nil? ? '' : element[:value].to_s
  end

  def select_sheet(sheet_id)
    @config.select(sheet_id)
    patch(message: '')
  end

  def edit_sheet(sheet_id) = patch(editing: sheet_id)

  def save_sheet_name(sheet_id)
    return unless state[:editing] == sheet_id

    @config.rename(sheet_id, input_value("#sheet-name-#{sheet_id}"))
    patch(editing: '')
  end

  def remove_sheet(sheet_id)
    @config.remove(sheet_id)
    patch(phase: @config.missing? ? 'nosheet' : state[:phase], editing: '', message: '')
  end

  def on_score_input(*_a) = patch(score: score_value)
  def save_rating(*_a) = guard('保存') { do_save_rating }

  def do_save_rating
    proposal = current
    return if proposal.nil? || state[:busy]
    return if state[:score].to_s.empty?

    score = state[:score].to_s.to_f
    if score < 1 || score > 5 || score != score.round
      flash('Rating must be a whole number from 1 to 5.')
      return
    end

    patch(busy: true, toast: '')
    @ratings.post(proposal.row, score.to_i.to_s)
    patch(busy: false)
    keep_index(proposal.row)
    flash('保存しました')
  rescue Spreadsheet::Error => error
    patch(busy: false)
    hint = error.status == 400 ? '「Ratings」タブが無いかもしれません。' : ''
    flash("保存に失敗 (#{error.status}) #{hint}#{error.message}")
  end

  def on_comment_input(*_a)
    proposal = current
    @drafts.write(proposal.row, comment_value) unless proposal.nil?
  end

  def post_comment(*_a) = guard('投稿') { do_post_comment }

  def do_post_comment
    proposal = current
    return if proposal.nil? || state[:busy]

    body = comment_value
    if body.empty?
      flash('Comment is empty.')
      return
    end

    patch(busy: true, toast: '')
    @comments.post(proposal.row, body)
    @drafts.clear(proposal.row)
    comment_el[:value] = ''
    patch(busy: false)
    keep_index(proposal.row)
    flash('コメントを投稿しました')
  rescue Spreadsheet::Error => error
    patch(busy: false)
    hint = error.status == 400 ? '「Comments」タブが無いかもしれません。' : ''
    flash("投稿に失敗 (#{error.status}) #{hint}#{error.message}")
  end

  def set_state(row, new_state) = guard('保存') { do_set_state(row, new_state) }

  def do_set_state(row, new_state)
    return if state[:busy]

    patch(busy: true, toast: '')
    @states.post(row, new_state)
    patch(busy: false)
    keep_index(row)
    flash("#{@states.label(row)} にしました")
  rescue Spreadsheet::Error => error
    patch(busy: false)
    hint = error.status == 400 ? '「States」タブが無いかもしれません。' : ''
    flash("保存に失敗 (#{error.status}) #{hint}#{error.message}")
  end

  def edit_tags(*_a)
    proposal = current
    patch(tag_edit: proposal.nil? ? 0 : proposal.row)
  end

  def cancel_tags(*_a) = patch(tag_edit: 0)

  def pick_tag(tag)
    element = tag_el
    return if element.nil?

    element[:value] = @tags.to_text(@tags.parse("#{tag_value}#{Tags::SEPARATOR}#{tag}"))
  end

  def save_tags(*_a) = guard('保存') { do_save_tags }

  def do_save_tags
    proposal = current
    return if proposal.nil? || state[:busy]

    list = @tags.parse(tag_value.downcase)

    patch(busy: true, toast: '')
    @tags.post(proposal.row, list)
    patch(busy: false)
    keep_index(proposal.row)
    patch(tag_edit: 0)
    flash('タグを保存しました')
  rescue Spreadsheet::Error => error
    patch(busy: false)
    hint = error.status == 400 ? '「Tags」タブが無いかもしれません。' : ''
    flash("保存に失敗 (#{error.status}) #{hint}#{error.message}")
  end

  def keep_index(row)
    index = visible_proposals.index_of(row)
    patch(index: index) unless index < 0
  end

  def comment_el = JS.document.querySelector('.rate-comment')
  def score_el = JS.document.querySelector('.rate-score')
  def tag_el = JS.document.querySelector('.tag-input')

  def score_value
    element = score_el
    element.nil? ? '' : element[:value].to_s
  end

  def comment_value
    element = comment_el
    element.nil? ? '' : element[:value].to_s
  end

  def tag_value
    element = tag_el
    element.nil? ? '' : element[:value].to_s
  end

  def show_at(index) = guard('表示') { open_at(index) }

  # 描画は hashchange のハンドラで行う
  def open_at(index)
    list = visible_proposals
    return if list.empty?

    index = 0 if index < 0
    index = list.size - 1 if index >= list.size
    Permalink.show(list[index].row)
  end

  def on_hashchange(*_a)
    return if state[:phase] != 'list' && state[:phase] != 'detail'

    guard('表示') { follow_permalink }
  end

  def follow_permalink
    row = Permalink.row(JS.global[:location][:hash].to_s)
    if row.nil?
      return_to_list
    else
      index = visible_proposals.index_of(row)
      if index < 0
        Permalink.clear
        return_to_list
        flash('リンク先のプロポーザルが見つかりませんでした')
      else
        show(index)
      end
    end
  end

  def show(index)
    rating = @ratings.by_current_user_for(visible_proposals[index].row)
    patch(phase: 'detail', index: index, score: rating.nil? ? '' : rating.score,
          toast: '', tag_edit: 0)
  end

  def back_to_list(*_a)
    Permalink.clear
    return_to_list
  end

  def return_to_list
    @synced_row = nil
    patch(phase: 'list', toast: '', tag_edit: 0)
  end

  def local_storage = JS.global[:localStorage]

  # PicoRuby は未捕捉例外が出るとタスクが無言で止まる。イベントハンドラは
  # 必ずここを通して、失敗を画面に出す。
  def guard(label)
    yield
  rescue => error
    patch(busy: false)
    flash("#{label}: #{error.class} #{error.message}")
  end

  def flash(message)
    patch(toast: message)
    JS.global.setTimeout(2600) { patch(toast: '') }
  end

  def render_mail
    component(Mail, preserve: true, proposals: @proposals, states: @states, mails: @mails,
              on_back: -> { back_to_list }, on_flash: ->(message) { flash(message) })
  end

  def render
    div(class: 'app') do
      case state[:phase]
      when 'setup'   then render_setup
      when 'nosheet' then render_nosheet
      when 'signin'  then render_signin
      when 'loading' then div(class: 'center') { '読み込み中…' }
      when 'error'   then render_error
      when 'list'    then render_list
      when 'detail'  then render_detail
      when 'mail'    then render_mail
      end
      div(class: state[:toast].empty? ? 'toast' : 'toast on') { state[:toast] }
    end
  end
end

Funicular.start(App, container: 'app')
