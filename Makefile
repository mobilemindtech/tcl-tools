# tools - Tcl utilities (lists, dicts, assert, props, tcldoc)
#
#   make check-deps      check required packages
#   make test            run the test suite
#   make install         install into $(DESTDIR)$(LIBDIR)/tools
#   make uninstall       remove the installed package
#
# Variables:
#   TCLSH    tcl shell used to detect paths and run tests (default: tclsh)
#   LIBDIR   Tcl library directory (default: [info library] of TCLSH)
#   DESTDIR  staging root for packaging (default: empty)

TCLSH   ?= tclsh
LIBDIR  ?= $(shell echo 'puts [info library]' | $(TCLSH))
DESTDIR ?=

PACKAGE := tools
VERSION := $(shell sed -n 's/^package provide tools \([0-9.]*\).*/\1/p' lib.tcl)
SOURCES := pkgIndex.tcl lib.tcl assert.tcl dicts.tcl lists.tcl props.tcl tcldoc.tcl
DOCS    := README.md Documentation.md LICENSE

INSTALL_DIR := $(DESTDIR)$(LIBDIR)/$(PACKAGE)

.PHONY: all help install uninstall test check-deps version

all: help

help:
	@echo "$(PACKAGE) $(VERSION)"
	@echo ""
	@echo "Targets:"
	@echo "  check-deps   check that the required Tcl packages are available"
	@echo "  test         run the test suite"
	@echo "  install      install into $(INSTALL_DIR)"
	@echo "  uninstall    remove $(INSTALL_DIR)"
	@echo "  version      print the package version"
	@echo ""
	@echo "Variables:"
	@echo "  TCLSH=$(TCLSH)"
	@echo "  LIBDIR=$(LIBDIR)"
	@echo "  DESTDIR=$(DESTDIR)"

version:
	@echo $(VERSION)

check-deps:
	@printf '%s\n' \
	  'set missing {}' \
	  'foreach p {TclOO} {' \
	  '  if {[catch {package require $$p} v]} { lappend missing $$p } else { puts "ok      $$p $$v" }' \
	  '}' \
	  'foreach p {} {' \
	  '  if {[catch {package require $$p} v]} { puts "absent  $$p (optional)" } else { puts "ok      $$p $$v" }' \
	  '}' \
	  'if {[llength $$missing]} { puts stderr "missing required packages: $$missing"; exit 1 }' \
	  | $(TCLSH)

test:
	$(TCLSH) tests/all.tcl

install:
	@test -n "$(LIBDIR)" || { echo "could not detect LIBDIR, set it: make install LIBDIR=..."; exit 1; }
	install -d "$(INSTALL_DIR)"
	install -m 644 $(SOURCES) $(DOCS) "$(INSTALL_DIR)"
	@echo "$(PACKAGE) $(VERSION) installed in $(INSTALL_DIR)"

uninstall:
	@test -n "$(LIBDIR)" || { echo "could not detect LIBDIR, set it: make uninstall LIBDIR=..."; exit 1; }
	@if [ -f "$(INSTALL_DIR)/pkgIndex.tcl" ]; then \
	  rm -f $(addprefix "$(INSTALL_DIR)"/,$(SOURCES) $(DOCS)); \
	  rmdir "$(INSTALL_DIR)" 2>/dev/null || echo "$(INSTALL_DIR) not empty, kept"; \
	  echo "$(PACKAGE) removed from $(INSTALL_DIR)"; \
	else \
	  echo "$(PACKAGE) is not installed in $(INSTALL_DIR)"; \
	fi
