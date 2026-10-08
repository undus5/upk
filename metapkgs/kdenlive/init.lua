m = {}

pkg_id = "kdenlive"
exec_path = string.format("%s/%s/%s.AppImage", apps_dir, pkg_id, pkg_id)

function fetch_remote_version ()
   local url = "https://download.kde.org/stable/kdenlive/"
   local pattern_v = "[0-9]+\\.[0-9]+\\.*[0-9]*"
   local pattern_h = string.format('href="%s', pattern_v)
   local cmdl, f, version_dict, version_out, version_in
   cmdl = "curl -s %s | grep -Eo '%s' | grep -Eo '%s' | uniq"
   cmdl = string.format(cmdl, url, pattern_h, pattern_v)
   versions = {}
   f = io.popen(cmdl)
   for l in f:lines() do
      table.insert(versions, l)
   end
   f:close()
   version_out = "0.0.0.0"
   for _, v in ipairs(versions) do
      if compare_dot_version(v, version_out) then
         version_out = v
      end
   end
   url = "https://download.kde.org/stable/kdenlive/" .. version_out .. "/linux/"
   pattern_v = "kdenlive-[0-9.]+-x86_64\\.AppImage"
   pattern_h = string.format('href="%s', pattern_v)
   cmdl = "curl -s %s | grep -Eo '%s' | grep -Eo '%s' | uniq | tail -n 1"
   cmdl = string.format(cmdl, url, pattern_h, pattern_v)
   versions = {}
   f = io.popen(cmdl)
   local filename = f:read("l")
   f:close()
   version_in = filename:match("[0-9.]+")
   return version_out, version_in
end

function m.install ()
   local version_out, version_in, filename, save_path, download_url, ok

   local local_version = get_local_version(pkg_id)
   if local_version and local_version == "locked" then
      return false
   end

   io.write(string.format("[%s] fetching release info ... ", pkg_id))

   version_out, version_in = fetch_remote_version()

   outdated = is_local_version_outdated(pkg_id, version_in)

   if outdated then
      io.write("outdated\n")
   else
      io.write("up to date\n")
      return false
   end

   filename = string.format("%s-%s-x86_64.AppImage", pkg_id, version_in)
   download_url = "https://download.kde.org/stable/kdenlive/%s/linux/%s"
   download_url = string.format(download_url, version_out, filename)

   save_path = download_file(pkg_id, download_url, filename)

   if not save_path then
      return false
   end

   backup_old_installed(pkg_id)

   ok = install_binfile(pkg_id, save_path, exec_path)
   if ok then
      write_version(pkg_id, remote_version)
      m.enable()
   end
end

function m.enable ()
   enable(pkg_id, exec_path)
end

return m
