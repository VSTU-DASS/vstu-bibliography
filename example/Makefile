TYPST ?= typst

# example.typ импортирует lib.typ из родительской директории, поэтому
# --root должен охватывать обе - достаточно указать на саму библиотеку
# (vstu-bibliography/), а не на корень объемлющего проекта.
MAKEFILE_DIR := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
ROOT := $(abspath $(MAKEFILE_DIR)..)

.PHONY: example watch clean

example:
	$(TYPST) compile --root $(ROOT) $(MAKEFILE_DIR)example.typ $(MAKEFILE_DIR)example.pdf

watch:
	$(TYPST) watch --root $(ROOT) $(MAKEFILE_DIR)example.typ $(MAKEFILE_DIR)example.pdf

clean:
	rm -f $(MAKEFILE_DIR)example.pdf
