m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "drawio.png" },
   { type = "entry", basename = "drawio.desktop", exec = "drawio.AppImage" },
}

function m.fetch (id)
   local github_repo = "jgraph/drawio-desktop"
   local dl_arch = { x86_64 = "x86_64", aarch64 = "arm64" }
   if not dl_arch[cpu_arch] then
      io.stderr:write(string.format(
         "[%s] cpu arch not supported: %s\n", id, cpu_arch
      ))
      return false
   end
   local dlname_tpl = string.format(
      "drawio-%s-%s.AppImage",
      dl_arch[cpu_arch], vmark
   )
   local rver, dlname, dlurl = leaf.fetch_github_release(
      github_repo, dlname_tpl
   )
   if not dlurl then
      return false
   end
   local db = load_db(id)
   db.remote_version = rver
   db.download_name = dlname
   db.download_url = dlurl
   return save_db(id, db)
end

function m.pull (id)
   return leaf.pull_release(id)
end

function m.unpack (id)
   return leaf.unpack_release(id, leaf.copy_binary, "binary")
end

function m.info (id)
   io.write("[drawio] repo: https://github.com/jgraph/drawio-desktop\n")
end

return m
