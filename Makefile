.PHONY: run install uninstall check

run:
	quickshell --no-duplicate --path .

check:
	sh ./install.sh check

install:
	sh ./install.sh install

uninstall:
	sh ./install.sh uninstall
