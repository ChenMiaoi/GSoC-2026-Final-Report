#!/usr/bin/env bash
set -euo pipefail

linux_dir="${1:-vendor/linux}"
config_tool="$linux_dir/scripts/config"

if [[ ! -d "$linux_dir" ]]; then
	echo "Linux tree not found: $linux_dir" >&2
	exit 1
fi

make -C "$linux_dir" ARCH=x86_64 scripts/config >/dev/null

enable_builtin=(
	EROFS_FS
	EROFS_FS_DEBUG
	EROFS_FS_XATTR
	EROFS_FS_POSIX_ACL
	EROFS_FS_SECURITY
	EROFS_FS_BACKED_BY_FILE
	EROFS_FS_ZIP
	EROFS_FS_ZIP_LZMA
	EROFS_FS_ZIP_DEFLATE
	EROFS_FS_ZIP_ZSTD
	EROFS_FS_ZIP_ACCEL
	EROFS_FS_ONDEMAND
	EROFS_FS_PCPU_KTHREAD
	EROFS_FS_PCPU_KTHREAD_HIPRI
	EROFS_FS_PAGE_CACHE_SHARE
	DEVTMPFS
	DEVTMPFS_MOUNT
	BLK_DEV_INITRD
	VIRTIO
	VIRTIO_PCI
	VIRTIO_BLK
)

for opt in "${enable_builtin[@]}"; do
	"$config_tool" --file "$linux_dir/.config" --enable "$opt"
done

make -C "$linux_dir" ARCH=x86_64 olddefconfig >/dev/null

echo "Enabled EROFS kernel options:"
grep '^CONFIG_EROFS' "$linux_dir/.config" | sort
