-- Rex for Mac runs every action from this file, even for sessions on remote
-- hosts. A remote host's login shell may be bash and not ours to change, so
-- new terminals there start zsh; local terminals keep the app's own New Tab
-- and Split Pane.

local function zsh_terminal(ctx)
  local options = { shell = "zsh" }
  local reported = ctx.block_id
    and rex.block.call("com.superlogical.terminal", "pwd", { block_id = ctx.block_id })
  if reported and reported.pwd then
    options.cwd = (reported.pwd:gsub("^file://[^/]*", ""))
  end
  return rex.layout.block{ flavor = "com.superlogical.terminal.shell", options = options }
end

rex.action{
  name = "new_tab",
  title = "New Tab (zsh)",
  run = function(ctx)
    if not ctx.server then
      rex.client.queue("client.tab.new")
      return
    end
    local _, err = rex.session.new_window{ layout = zsh_terminal(ctx) }
    if err ~= nil then error(err, 0) end
  end,
}

local split_sides = {
  right = { direction = "horizontal", side = "after" },
  left = { direction = "horizontal", side = "before" },
  down = { direction = "vertical", side = "after" },
  up = { direction = "vertical", side = "before" },
}

rex.action{
  name = "split_pane",
  title = "Split Pane (zsh)",
  args = { direction = "string" },
  run = function(ctx, args)
    if not ctx.server then
      rex.client.queue("pane.split", { direction = args.direction })
      return
    end
    local side = split_sides[args.direction]
    local _, err = rex.session.new_split{
      anchor_id = ctx.block_id,
      direction = side.direction,
      side = side.side,
      focus = true,
      layout = zsh_terminal(ctx),
    }
    if err ~= nil then error(err, 0) end
  end,
}

-- At the left or right edge of a tab there is no pane to move to, so focus
-- moves to the previous or next tab instead. The app follows server-side pane
-- focus but not server-side tab changes, so tabs change through its actions.
local edge_tabs = { left = "client.tab.previous", right = "client.tab.next" }

rex.action{
  name = "focus_pane_or_tab",
  title = "Focus Pane or Tab",
  args = { direction = "string" },
  run = function(ctx, args)
    local before, err = rex.session.view{}
    if err ~= nil then error(err, 0) end
    local moved
    moved, err = rex.session.focus_direction{ direction = args.direction, wrap = false }
    if err ~= nil then error(err, 0) end
    -- focus_direction leaves the revision unchanged when no pane lies that way.
    local edge_tab = edge_tabs[args.direction]
    if moved.revision == before.revision and edge_tab then
      rex.client.queue(edge_tab)
    end
  end,
}

rex.bind("cmd+t", "new_tab")
rex.bind("cmd+d", "split_pane", { direction = "right" })
rex.bind("shift+cmd+right", "split_pane", { direction = "right" })
rex.bind("shift+cmd+left", "split_pane", { direction = "left" })
rex.bind("shift+cmd+d", "split_pane", { direction = "down" })
rex.bind("shift+cmd+down", "split_pane", { direction = "down" })
rex.bind("shift+cmd+up", "split_pane", { direction = "up" })
rex.bind("alt+h", "focus_pane_or_tab", { direction = "left" })
rex.bind("alt+j", "focus_pane_or_tab", { direction = "down" })
rex.bind("alt+k", "focus_pane_or_tab", { direction = "up" })
rex.bind("alt+l", "focus_pane_or_tab", { direction = "right" })
