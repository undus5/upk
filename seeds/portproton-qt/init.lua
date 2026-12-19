m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "portproton-qt.svg" },
   { type = "entry", basename = "portproton-qt.desktop", exec = "portproton-qt.AppImage" },
}

function m.fetch (id)
   local github_repo = "linux-gaming-ru/PortProtonQt"
   local dl_arch = { x86_64 = "x86_64", aarch64 = nil }
   if not dl_arch[cpu_arch] then
      io.stderr:write(string.format(
         "[%s] cpu arch not supported: %s\n", id, cpu_arch
      ))
      return false
   end
   local dlname_tpl = string.format(
      "PortProtonQt-%s-anylinux-%s.AppImage",
      leaf.vmark, dl_arch[cpu_arch]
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
      "[%s] repo: https://github.com/linux-gaming-ru/PortProtonQt\n", id
   ))
end

return m
