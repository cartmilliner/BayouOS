
# ---- BayouOS additions (appended to releng profiledef.sh by build.sh) ----
file_permissions+=(
  ["/usr/local/bin/bayou-info"]="0:0:755"
  ["/usr/local/bin/bayou-boot-report"]="0:0:755"
  ["/usr/local/bin/bayou-theme"]="0:0:755"
  ["/etc/nftables.conf"]="0:0:600"
)
