m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "peazip-pack.png" },
   { type = "icon", basename = "peazip-unpack.png" },
   { type = "entry", basename = "peazip-pack.desktop", exec = "peazip" },
   { type = "entry", basename = "peazip-unpack.desktop", exec = "peazip" },
}

function m.fetch (id)
   local github_repo = "peazip/PeaZip"
   local dl_arch = { x86_64 = "x86_64", aarch64 = "aarch64" }
   if not dl_arch[cpu_arch] then
      io.stderr:write(string.format(
         "[%s] cpu arch not supported: %s\n", id, cpu_arch
      ))
      return false
   end
   local tpls = {
      x86_64 = "peazip_portable-%s.LINUX.Qt6.x86_64.tar.gz",
      aarch64 = "peazip_portable-%s.LINUX.GTK2.aarch64.tar.gz"
   }
   local dlname_tpl = string.format(
      tpls[cpu_arch],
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
   return leaf.unpack_release(id, leaf.extract_archive, "tarball")
end

function m.info (id)
   io.write(string.format(
      "[%s] repo: https://github.com/peazip/PeaZip\n", id
   ))
end

return m
