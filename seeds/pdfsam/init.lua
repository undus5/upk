m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "pdfsam.svg" },
   { type = "entry", basename = "pdfsam.desktop", exec = "bin/pdfsam.sh" },
}

function m.fetch (id)
   local github_repo = "torakiki/pdfsam"
   local dl_arch = { x86_64 = "x64", aarch64 = nil }
   if not dl_arch[cpu_arch] then
      io.stderr:write(string.format(
         "[%s] cpu arch not supported: %s\n", id, cpu_arch
      ))
      return false
   end
   local dlname_tpl = string.format(
      "pdfsam-basic-%s-linux-%s.tar.gz",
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
   return leaf.unpack_release(id, leaf.extract_archive, "tarball")
end

function m.info (id)
   io.write(string.format(
      "[%s] repo: https://github.com/torakiki/pdfsam\n", id
   ))
end

return m
