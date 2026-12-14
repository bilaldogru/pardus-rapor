CC = gcc
CFLAGS = -std=c11 -Wall -Wextra -Wpedantic -O2

sistem-bilgi: src/sistem.c
	$(CC) $(CFLAGS) $< -o $@

.PHONY: test clean
test: sistem-bilgi
	bash tests/test.sh
	bash tests/cron-test.sh
	bash tests/tui-test.sh
	bash tests/gui-test.sh

clean:
	rm -f sistem-bilgi
