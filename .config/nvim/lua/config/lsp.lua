vim.o.completeopt = "menu,menuone,noinsert,fuzzy,popup"

-- Rank completion items by how well they match the typed word, falling back to
-- the server's own ranking (sortText). Neovim's built-in sort only uses
-- sortText when the server marks the list as incomplete (rust-analyzer does),
-- which lets loose matches like `JoinPathsError` beat `PathBuf` for "Path".
local function match_rank(item, prefix)
	local word = item.word or ""
	if prefix == "" then
		return 3
	elseif word == prefix then
		return 0
	elseif vim.startswith(word, prefix) then
		return 1
	elseif vim.startswith(word:lower(), prefix:lower()) then
		return 2
	end
	return 3
end

local function completion_cmp(a, b)
	local col = vim.api.nvim_win_get_cursor(0)[2]
	local prefix = vim.api.nvim_get_current_line():sub(1, col):match("[%w_]*$") or ""
	local ra, rb = match_rank(a, prefix), match_rank(b, prefix)
	if ra ~= rb then
		return ra < rb
	end
	local ia = vim.tbl_get(a, "user_data", "nvim", "lsp", "completion_item") or {}
	local ib = vim.tbl_get(b, "user_data", "nvim", "lsp", "completion_item") or {}
	return (ia.sortText or ia.label or "") < (ib.sortText or ib.label or "")
end

vim.api.nvim_create_autocmd("LspAttach", {
	callback = function(ev)
		local client = vim.lsp.get_client_by_id(ev.data.client_id)
		if client and client:supports_method("textDocument/completion") then
			-- By default autotrigger only fires on the server's trigger characters
			-- (e.g. `.` and `:`), so also trigger on every identifier character.
			local provider = client.server_capabilities.completionProvider
			if provider then
				local chars = provider.triggerCharacters or {}
				for c in ("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_"):gmatch(".") do
					if not vim.tbl_contains(chars, c) then
						table.insert(chars, c)
					end
				end
				provider.triggerCharacters = chars
			end
			vim.lsp.completion.enable(true, client.id, ev.buf, {
				autotrigger = true,
				cmp = completion_cmp,
			})
		end
	end,
})
