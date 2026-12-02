module Index
  def render_list
    rows = visible_proposals
    div(class: 'list-wrap') do
      div(class: 'bar') do
        div(class: 'bar-title') { 'CFP Review App' }
        div(class: 'bar-sub') { "#{rows.size} proposals" }
        button(class: 'btn btn-default btn-sm', onclick: :toggle_anonymous) do
          anonymous? ? 'Show Speakers' : 'Hide Speakers'
        end
        button(class: 'btn btn-default btn-sm', onclick: :reset_sort) { 'Reset Sort' }
        button(class: 'btn btn-default btn-sm', onclick: :open_mail) { 'Mail' }
      end
      div(class: 'table-scroll') do
        table(class: 'datatable proposal-list') do
          thead do
            tr(class: 'filter-row') do
              th { '' }
              th { '' }
              th { '' }
              th { input(type: 'text', class: 'f-speaker', oninput: :on_filter_speaker) } unless anonymous?
              th { input(type: 'text', class: 'f-title', oninput: :on_filter_title) }
              th { input(type: 'text', class: 'f-tag', oninput: :on_filter_tag) }
              th { render_state_filter }
              th { '' } unless anonymous?
              ''
            end
            tr(class: 'head-row') do
              render_sortable_header('score', 'Score')
              render_sortable_header('ratings', 'Ratings')
              render_sortable_header('standard_deviation', 'Standard Deviation')
              render_sortable_header('speaker', 'Speakers') unless anonymous?
              render_sortable_header('title', 'Talk Title')
              render_sortable_header('tags', 'Reviewer Tags')
              render_sortable_header('state', 'Status')
              th(class: 'actions') { 'Soft Actions' } unless anonymous?
              ''
            end
          end
          tbody do
            rows.each_with_index { |proposal, index| render_row(proposal, index) }
          end
        end
      end
    end
  end

  def render_sortable_header(key, label)
    th(class: "sortable h-#{key}", onclick: ->(*_a) { sort_by_column(key) }) do
      "#{label}#{@table.marker(key)}"
    end
  end

  # onclick を行に付けるとハンドラが呼ばれる時には伝播が完了して
  # stopPropagation が効かないため、セルごとに付けている
  def render_row(proposal, index)
    rating_count = @ratings.count(proposal.row)
    scores_visible = @ratings.scores_visible?(proposal)
    open = ->(*_event) { show_at(index) }
    tr(class: index == state[:index] ? 'proposal sel' : 'proposal') do
      td(class: 'c-num', onclick: open) { scores_visible ? @ratings.average_text(proposal.row) : '' }
      td(class: 'c-num', onclick: open) { rating_count == 0 ? '' : rating_count.to_s }
      td(class: 'c-num', onclick: open) do
        scores_visible ? @ratings.standard_deviation_text(proposal.row) : ''
      end
      td(class: 'c-speaker', onclick: open) { proposal.name } unless anonymous?
      td(class: 'c-title', onclick: open) { proposal.title }
      td(class: 'c-tags', onclick: open) { render_tag_labels(@tags.of(proposal.row)) }
      td(class: 'c-status', onclick: open) { render_state_label(proposal.row) }
      td(class: 'c-actions') { div(class: 'state-buttons') { render_state_buttons(proposal.row) } } unless anonymous?
      ''
    end
  end
end
