.PHONY: up install seed test perf down uninstall test-db test-client ords
up install seed test perf down uninstall test-db test-client ords:
	@bash scripts/run.sh $@
