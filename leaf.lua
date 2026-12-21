m = {}

function m.github_curl_cmdl (url)
   assert_cmd("curl")
   local github_token_file = home_dir .. "/.ssh/github-token.txt"
   local f, cmdl, token
   f = io.open(github_token_file, "r")
   if f then
      token = f:read("l")
      f:close()
   end
   cmdl = "curl -s --header 'X-GitHub-Api-Version: 2026-03-10'"
   if token then
      cmdl = cmdl .. string.format(" --header 'Authorization: Bearer %s'", token)
   end
   return cmdl .. " --url " .. url
end

m.vmark = "%g+"

function m.fetch_github_release (github_repo, dlname_tpl, args)
   if not args then
      args = { api_url = nil, tag_pattern = nil, std_curl = nil }
   end
   local api_url
   api_url = "https://api.github.com/repos/%s/releases"
   api_url = string.format(api_url, github_repo)
   api_url = args.api_url or api_url

   local cmdl, f, api_ret, obj
   cmdl = m.github_curl_cmdl(api_url)
   if args.std_curl then
      cmdl = "curl -s " .. api_url
   end
   f = io.popen(cmdl)
   api_ret = f:read("a")
   f:close()
   obj = json_decode(api_ret)
   if not obj then
      io.stderr:write(string.format("[error] invalid api return: %s\n", api_url))
      return nil
   end

   local releases
   if obj[1] and obj[1].tag_name then
      releases = obj
   elseif obj.tag_name then
      releases = { obj }
   end
   if not releases then
      return nil
   end

   if not dlname_tpl then
      return releases[1].tag_name
   end

   local dlname_pattern
   dlname_pattern = dlname_tpl:gsub("([%-%.])", "%%%1")

   local tag_pattern = args.tag_pattern or "^[v]?[%d%.]+[%-]?[%d]?$"
   local remote_version, download_url, download_name
   for _, r in ipairs(releases) do
      remote_version = r.tag_name:match(tag_pattern)
      for _, a in ipairs(r.assets) do
         if a.name:match(dlname_pattern) then
            download_name = a.name
            download_url = a.browser_download_url
            break
         end
      end
      if remote_version and download_url then
         break
      end
   end
   v_digits = remote_version:match("[%d%.]+[%-]?[%d]?$")

   if not download_name:match(v_digits) then
      local repo_name = github_repo:gsub("%g+/", "")
      local file_ext = ""
      file_ext = dlname_tpl:match("%.zip") or file_ext
      file_ext = dlname_tpl:match("%.tar%.%l+") or file_ext
      file_ext = dlname_tpl:match("%.AppImage") or file_ext
      download_name = string.format(
         "%s-%s-%s%s", repo_name, remote_version, cpu_arch, file_ext
      )
   end

   return remote_version, download_name, download_url
end

function m.download_file (download_url, save_path)
   local cmdl = string.format("curl -#L -o %s --url %s", save_path, download_url)
   if not os.execute(cmdl) then
      io.stderr:write(string.format("[error] download failed: %s\n", download_url))
      return false
   end
   return true
end

function m.pull_release (id)
   local save_dir = dl_dir .. "/" .. id
   mkdir_if_not_exist(save_dir)
   local db = load_db(id)
   local save_path = save_dir .. "/" .. db.download_name
   io.write(string.format("[%s] download %s ...\n", id, db.download_name))
   if file_exists(save_path) then
      io.write(string.format("[%s] found in cache: %s\n", id, db.download_name))
   else
      if not m.download_file(db.download_url, save_path) then
         return false
      else
         io.write(string.format("[%s] saved %s\n", id, db.download_name))
      end
   end
   return true
end

function m.extract_archive (save_path, pre_path, archive_type, unpack_dir)
   local unpack_cmd = {
      tarball = string.format("tar xf %s -C %s;", save_path, unpack_dir),
      zip = string.format("unzip -q %s -d %s;", save_path, unpack_dir)
   }
   if not unpack_cmd[archive_type] then
      io.stderr:write(string.format("[%s] [error] invalid archive type: %s\n", id, archive_type))
      return false
   end
   if archive_type == "tarball" then
      assert_cmd("tar")
   elseif archive_type == "zip" then
      assert_cmd("unzip")
   end
   mkdir_if_not_exist(unpack_dir)
   mkdir_if_not_exist(pre_path)

   local cmdl, ok, f

   cmdl = unpack_cmd[archive_type]
   ok = os.execute(cmdl)
   if not ok then
      io.stderr:write(string.format("[error] unpack failed: %s\n", save_path))
      return false
   end

   local sub_dirs, sub_nodes_total

   sub_dirs = {}
   cmdl = "find " .. unpack_dir .. " -mindepth 1 -maxdepth 1 -type d"
   f = io.popen(cmdl)
   for d in f:lines() do
      table.insert(sub_dirs, d)
   end
   f:close()

   cmdl = "find " .. unpack_dir .. " -mindepth 1 -maxdepth 1 | wc -l"
   f = io.popen(cmdl)
   sub_nodes_total = tonumber(f:read("l"))
   f:close()

   if #sub_dirs == 1 and sub_nodes_total == 1 then
      -- has wrapping directory
      cmdl = "mv %s/* %s; /bin/rm -rf %s;"
      cmdl = string.format(cmdl, sub_dirs[1], pre_path, unpack_dir)
   else
      -- no wrapping directory
      cmdl = string.format("mv %s/* %s;", unpack_dir, pre_path)
   end

   ok = os.execute(cmdl)
   if not ok then
      io.stderr:write(string.format("[error] unpack failed: mv %s\n", unpack_path))
      return false
   end
   local id = pre_path:match("/[^/]+$"):sub(2)
   io.write(string.format("[%s] unpacked to app.pre\n", id))
   return ok
end

function m.copy_binary (save_path, pre_path, archive_type, unpack_dir)
   mkdir_if_not_exist(pre_path)
   local file_ext = save_path:match("%.AppImage$") or ""
   local id = pre_path:match("/[^/]+$"):sub(2)
   local pre_bin_path = string.format("%s/%s%s", pre_path, id, file_ext)
   local ok = os.execute(string.format(
      "cp -f %s %s && chmod u+x %s", save_path, pre_bin_path, pre_bin_path
   ))
   if not ok then
      io.stderr:write(string.format("[%s] [error] copy binary failed\n", id))
      return false
   end
   io.write(string.format("[%s] copied binary to app.pre\n", id))
   return ok
end

function m.unpack_release (id, extract_func, archive_type)
   local save_dir = dl_dir .. "/" .. id
   local unpack_dir = save_dir .. "/unpack"
   local pre_path = app_pre_dir .. "/" .. id
   local db = load_db(id)
   local save_path = save_dir .. "/" .. db.download_name
   if not file_exists(save_path) then
      io.stderr:write(string.format("[%s] [error] file not found: %s\n", id, db.download_name))
      return false
   end
   if dir_exists(pre_path) then
      io.write("[info] pre unpacked exists, skipped\n")
      return true
   end
   return extract_func(save_path, pre_path, archive_type, unpack_dir)
end

function m.compare_dot_version (version_a, version_b)
   local xyz_a = {}
   for v in version_a:gmatch("[^%.]+") do
      table.insert(xyz_a, tonumber(v))
   end
   local xyz_b = {}
   for v in version_b:gmatch("[^%.]+") do
      table.insert(xyz_b, tonumber(v))
   end
   local a_gt_b = false
   for i, v in ipairs(xyz_a) do
      if not xyz_b[i] then
         xyz_b[i] = 0
      end
      if xyz_a[i] > xyz_b[i] then
         a_gt_b = true
         break
      elseif xyz_a[i] < xyz_b[i] then
         break
      end
   end
   return a_gt_b
end

return m
