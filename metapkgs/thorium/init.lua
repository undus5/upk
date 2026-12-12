m = {}

pkg_id = "thorium"
exec_path = string.format("%s/%s/%s.AppImage", apps_dir, pkg_id, pkg_id)

function m.install ()
   local github_repo = "edrlab/thorium-reader"
   local filename_pattern = string.format("Thorium-%s-x86_64.AppImage", xyz_mark)
   local ok = install_binfile_release(pkg_id, github_repo, filename_pattern, exec_path)
   if ok then
      m.enable()
   end
end

function m.enable ()
   enable(pkg_id, exec_path)
end

return m
