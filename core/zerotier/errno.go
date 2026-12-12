package zerotier

import "fmt"

// errnoName 把一个 errno 数字换成人读的名字（只用于日志）。
//
// 非 cgo 文件：日志摘要（D1 sendto-fail / errno 直方图）在纯逻辑层就要用到它，
// 放在 diag.go（//go:build cgo）会让单元测试与 !cgo 构建都拿不到。
func errnoName(e int) string {
	switch e {
	case 0:
		return "OK"
	case 1:
		return "EPERM"
	case 9:
		return "EBADF"
	case 11:
		return "EAGAIN"
	case 12:
		return "ENOMEM"
	case 13:
		return "EACCES"
	case 16:
		return "EBUSY"
	case 22:
		return "EINVAL"
	case 32:
		return "EPIPE"
	case 88:
		return "ENOTSOCK"
	case 89:
		return "EDESTADDRREQ"
	case 90:
		return "EMSGSIZE"
	case 91:
		return "EPROTOTYPE"
	case 92:
		return "ENOPROTOOPT"
	case 95:
		return "EOPNOTSUPP"
	case 97:
		return "EAFNOSUPPORT"
	case 98:
		return "EADDRINUSE"
	case 99:
		return "EADDRNOTAVAIL"
	case 100:
		return "ENETDOWN"
	case 101:
		return "ENETUNREACH"
	case 103:
		return "ECONNABORTED"
	case 104:
		return "ECONNRESET"
	case 105:
		return "ENOBUFS"
	case 107:
		return "ENOTCONN"
	case 110:
		return "ETIMEDOUT"
	case 111:
		return "ECONNREFUSED"
	case 113:
		return "EHOSTUNREACH"
	}
	return fmt.Sprintf("errno%d", e)
}
