vim.o.completeopt = "menu,menuone,noinsert,fuzzy,popup"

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
			vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
		end
	end,
})
