.PHONY: check validate lint test

PLUGINS := $(wildcard plugins/*)
SCRIPTS := $(wildcard plugins/*/skills/*/scripts/*.sh) $(wildcard plugins/*/tests/*.sh)
TESTS := $(wildcard plugins/*/tests/*.sh)

## Check — validate, lint, and test everything
check: validate lint test

validate:
	claude plugin validate .
	@for p in $(PLUGINS); do echo "claude plugin validate $$p"; claude plugin validate $$p || exit 1; done

lint:
	shellcheck $(SCRIPTS)

test:
	@for t in $(TESTS); do echo "== $$t"; bash $$t || exit 1; done
