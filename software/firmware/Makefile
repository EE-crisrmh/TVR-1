CC      ?= gcc
CFLAGS  ?= -std=c99 -Wall -Wextra -Wpedantic -Werror -Iinclude
SRC      = $(wildcard src/*.c)

.PHONY: test clean

test: build/test_main
	./build/test_main

build/test_main: $(SRC) tests/test_main.c $(wildcard include/*.h)
	mkdir -p build
	$(CC) $(CFLAGS) -o $@ $(SRC) tests/test_main.c -lm

clean:
	rm -rf build
