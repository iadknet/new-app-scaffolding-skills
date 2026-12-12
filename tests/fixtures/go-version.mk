# Test probes that run inside a rendered project's Makefile environment.
go-version:
	@go version

go-check:
	@scripts/go-check
