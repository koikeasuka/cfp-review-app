module SheetsClient
  TALK = 'Talk Session(20min固定)'
  SHOWCASE = 'Showcase Session'

  # 行番号は Proposals::TEST_ROWS([2, 3, 4, 7]) と噛み合わせてある。
  # 2,3,4,7 がテスト投稿、9 行目がレビュアー自身の投稿。
  FAKE = [
    ['2026/06/24 19:50', 't@example.com', 'テストタイトル', TALK,
     'test', 'test', '', '', 'テスト', '', '', ''],
    ['2026/06/25 21:28', 't@example.com', 'テストトーク', TALK,
     'test', 'test', '', '', 'テスト', '', '', ''],
    ['2026/06/25 22:05', 't@example.com', 'テストタイトル', SHOWCASE,
     'test', 'test', '', '', 'テスト', '', '', ''],
    ['2026/07/01 10:00', 'a@example.com', 'PicoRuby でトースターを焼く', TALK,
     'マイコンで温度制御をするときの、Ruby らしい書き方の話です。',
     "PID 制御を Ruby で書くと、係数の調整がそのままコードの読みやすさに出ます。\n\n" \
     "前半では素朴な実装から始めて、後半でヒープの使い方を詰めていきます。\n" \
     '実機のデモを交えます。',
     'トースターは誰の家にもあるので、聞いた人がその日から真似できます。',
     '実機を持ち込みます', '田中 花子', '組み込み Ruby を書いています',
     'tanaka', '@tanaka_h'],
    ['2026/07/02 12:30', 'b@example.com', 'mruby/c のスケジューラを読む', TALK,
     'タスクスケジューラの実装を1行ずつ追いかけます。',
     "コンテキストスイッチがどこで起きているかを、実際のコードで確かめます。\n" \
     "## 話す内容\n" \
     "コンテキストは **タスク単位** で切り替わります。\n" \
     "資料は https://example.com/slidesに置きます。\n" \
     "\n" \
     "- `mrb_run_step` の呼ばれ方\n" \
     "- [ソース](https://github.com/picoruby/picoruby)の読み方\n" \
     "- **ハマりどころ**\n" \
     "  - タスクを跨ぐ例外\n" \
     "  - 無限ループでの固まり方\n" \
     "\n" \
     "> wasm 版でも同じ仕組みが動いています。\n" \
     "\n" \
     "```\n" \
     "while true\n" \
     "  mrb_run_step\n" \
     "end\n" \
     '```',
     '内部を知ると、詰まったときの勘が働くようになります。',
     '', '鈴木 太郎', 'RTOS まわりが好きです', 'suzuki', ''],
    ['2026/07/03 22:17', 't@example.com', 'テスト4件目', SHOWCASE,
     'test', 'test', '', '', 'テスト', '', '', ''],
    ['2026/07/05 09:15', 'c@example.com', 'LED を光らせるだけの15分', SHOWCASE,
     'ひたすら光らせます。',
     "配線から書き込みまでを、その場で最初からやります。\n" \
     '初めての人が持ち帰れる最小構成を目指します。',
     '', 'ボードを配ります', '佐藤 次郎', '', '', 'sato_j'],
    ['2026/07/06 22:40', 'reviewer@example.com', 'ブレッドボードの上の Ruby', SHOWCASE,
     '短い Abstract。',
     "Abstract は短いが Details は長い、という投稿の見え方を確かめるための行。\n" \
     '本文はしっかりある。', '', '', '高橋 三郎', '', '', '']
  ]

  class << self
    def ratings_store
      $mock_ratings ||= [
        ['2026-08-30T01:00:00.000Z', 'alice@example.com', '5', '5', 'ぜひ聞きたい'],
        ['2026-08-30T02:00:00.000Z', 'bob@example.com',   '5', '4', 'デモの完成度次第'],
        ['2026-08-30T03:00:00.000Z', 'alice@example.com', '6', '3', ''],
        ['2026-08-30T04:00:00.000Z', 'bob@example.com',   '5', '3', '前言撤回。尺が足りないかも'],
        ['2026-08-30T05:00:00.000Z', 'alice@example.com', '9', '4', '本人には見せないコメント'],
        ['2026-08-30T06:00:00.000Z', 'bob@example.com',   '9', '2', 'これも見せない']
      ]
    end

    def tags_store
      $mock_tags ||= [
        ['2026-08-30T01:00:00.000Z', 'alice@example.com', '5', '推し, 要デモ確認'],
        ['2026-08-30T02:00:00.000Z', 'bob@example.com',   '6', '初心者向け']
      ]
    end

    def states_store
      $mock_states ||= [
        ['2026-08-31T01:00:00.000Z', 'alice@example.com', '5', 'accepted'],
        ['2026-08-31T02:00:00.000Z', 'alice@example.com', '6', 'soft waitlisted'],
        ['2026-08-31T03:00:00.000Z', 'alice@example.com', '8', 'soft rejected']
      ]
    end

    def mails_store
      $mock_mails ||= [
        ['テンプレートA', 'テスト用の件名A',
         "テスト用の本文です。\n" \
         "タイトル: {Title:}\n" \
         "発表スタイル: {Talk or Showcase:}\n" \
         "\n" \
         "{Talk:}Talk のときだけ出る行。\n" \
         '{Showcase:}Showcase のときだけ出る行。'],
        ['テンプレートB', 'テスト用の件名B',
         "テスト用の本文です。\n" \
         "タイトル: {Title:}\n" \
         "\n" \
         "{Showcase:\n" \
         "複数行のブロック。\n" \
         '2行目。Showcase のときだけ残る。}']
      ]
    end

    def store_for(range)
      case range
      when 'Ratings!A2:E' then ratings_store
      when 'Tags!A2:D'    then tags_store
      when 'States!A2:D'  then states_store
      when 'Mails!A2:C'   then mails_store
      else FAKE
      end
    end

    def get_values(_session, _sheet_id, range)
      [200, { values: store_for(range) }]
    end

    def append(_session, _sheet_id, range, cells)
      store_for(range) << cells
      [200, nil]
    end

    def to_rows(values)
      values.nil? ? [] : values
    end

    def error_message(_body)
      ''
    end
  end
end

class Session
  def identify
    @email = 'reviewer@example.com'
  end
end
