m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "obsidian.svg" },
   { type = "entry", basename = "obsidian.desktop", exec = "obsidian.AppImage" },
}

function m.fetch (id)
   local github_repo = "obsidianmd/obsidian-releases"
   local dl_arch = { x86_64 = "x86_64", aarch64 = nil }
   if not dl_arch[cpu_arch] then
      io.stderr:write(string.format(
         "[%s] cpu arch not supported: %s\n", id, cpu_arch
      ))
      return false
   end
   local dlname_tpl = string.format(
      "Obsidian-%s.AppImage",
      leaf.vmark
   )
   local v, n, u = leaf.fetch_github_release(github_repo, dlname_tpl)
   if not u then
      return false
   end
   local db = load_db(id)
   db.remote_version = v
   db.download_name = n
   db.download_url = u
   return save_db(id, db)
end

function m.pull (id)
   return leaf.pull_release(id)
end

function m.unpack (id)
   return leaf.unpack_release(id, leaf.copy_binary, "binary")
end

function m.info (id)
   io.write(string.format(
      "[%s] repo: https://github.com/obsidianmd/obsidian-releases\n", id
   ))
end

return m
