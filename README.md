# tools — Tcl utilities

Small helpers used by [tcldb](https://github.com/mobilemindtech/tcldb),
[request](https://github.com/mobilemindtech/tcl-request) and other packages:

| Module | Description |
|---|---|
| [lists](#lists) | `map`, `filter`, `fold`, `first`, `nth`, `findnext`, ... |
| [dicts](#dicts) | nested get with a default, map and update a key |
| [assert](#assert) | assertions for scripts and tests |
| [props](#props) | `Props`, a TclOO base class for objects with dynamic properties |
| [tcldoc](#tcldoc) | generates Markdown docs from code comments |

The generated API reference is in [Documentation.md](Documentation.md).

- [Requirements](#requirements)
- [Installation](#installation)
- [lists](#lists)
- [dicts](#dicts)
- [assert](#assert)
- [props](#props)
- [tcldoc](#tcldoc)
- [Tests](#tests)

## Requirements

- Tcl 8.6 or 9.0 (with TclOO, which is built in)

## Installation

With make, into the Tcl library directory of `tclsh` (`[info library]`):

```sh
make check-deps         # check the required packages
make test               # run the tests
sudo make install       # install into $(LIBDIR)/tools
make install LIBDIR=~/.local/lib/tcl   # or into another directory on auto_path
make uninstall
```

`TCLSH` selects the Tcl shell (`make install TCLSH=tclsh8.6`), and `DESTDIR`
sets a staging root for packaging.

With [tclp](https://github.com/mobilemindtech/tclp):

```sh
tclp pkg install https://github.com/mobilemindtech/tcl-tools
```

Or copy the repository directory into a directory on `auto_path`:

```tcl
lappend auto_path /path/to
package require tools
```

`package require tools` loads every module except `tcldoc`, which is a
command-line program.

### What is added to the global namespace

Loading the package:

- imports the `lists` and `dicts` commands into the global namespace;
- creates the global aliases listed in [lists](#lists) and [dicts](#dicts)
  (`listmap`, `lfirst`, `dictget`, ...).

`Props` and the `assert` commands are not imported. Import them yourself:

```tcl
namespace import ::tools::props::Props
namespace import ::tools::assert::*
```

## lists

Commands live in `::tools::lists`. You can call them in three ways:

```tcl
::tools::lists::map $l $lambda   ;# full name
lists map $l $lambda             ;# dispatcher (global)
listmap $l $lambda               ;# alias (global)
```

Lambdas are `apply` lambdas: `{{args} body}`.

| Command | Alias | Description |
|---|---|---|
| `map l lambda` | `listmap` | New list with `lambda` applied to each item |
| `filter l lambda` | `listfilter` | Items for which `lambda` returns true |
| `filtermap l filter map` | `lfiltermap` | `filter`, then `map` |
| `fold l acc lambda` | `lfold` | Reduce: `acc = lambda(acc, item)` for each item |
| `first l ?default?` | `lfirst` | First item, or `default` when the list is empty |
| `head l ?default?` | `lhead` | Same as `first` |
| `second l ?default?` | `lsecond` | Second item or `default` |
| `last l ?default?` | `llast` | Last item or `default` |
| `butlast l ?default?` | `lbutlast` | The item before the last one (`end-1`), or `default` |
| `tail l` | `ltail` | Every item except the first |
| `nth l index ?default?` | `lnth` | Item at `index`, or `default` when out of range |
| `nthrest l index` | `lnthrest` | Items from `index` to the end |
| `findnext l query ?-all? ?-size n? ?-default v?` | `lfindnext` | Items after `query` (see below) |

```tcl
lists map {1 2 3} {{x} {expr {$x * 2}}}                     ;# 2 4 6
lists filter {1 2 3 4} {{x} {expr {$x % 2 == 0}}}           ;# 2 4
lists filtermap {1 2 3 4} {{x} {expr {$x > 2}}} {{x} {expr {$x * 10}}}  ;# 30 40
lists fold {1 2 3} 0 {{acc x} {expr {$acc + $x}}}           ;# 6

lfirst {} none            ;# none
lsecond {a b c}           ;# b
llast {a b c}             ;# c
lbutlast {a b c}          ;# b
ltail {a b c}             ;# b c
lnth {a b c} 5 def        ;# def
lnthrest {a b c d} 2      ;# c d
```

### findnext

`findnext` returns what comes after `query` in a list. It is handy for
parsing `-option value` arguments:

| Option | Description |
|---|---|
| `-all` | Return the values after every match, not only the first |
| `-size n` | Return `n` items after each match (default 1) |
| `-default v` | Value returned when `query` is not found, or has no next item (only with size 1) |

```tcl
lfindnext {-u ana -p 1} -p                          ;# 1
lfindnext {a c d c y} c -all                        ;# d y
lfindnext {a -opt x y} -opt -size 2                 ;# x y
lfindnext {a -opt x y -opt z f} -opt -all -size 2   ;# {x y} {z f}
lfindnext {a b} -x -default none                    ;# none
lfindnext {a -x} -x                                 ;# error: index 1 has not next+1
```

Matches are exact (not glob patterns).

## dicts

Commands live in `::tools::dicts`.

| Command | Alias | Dispatcher | Description |
|---|---|---|---|
| `get d key ?key ...? default` | `dictget` | `dicts get` | Nested value, or `default` when a key is missing |
| `map d key lambda` | `dictmap` | `dicts map` | `lambda` applied to the value of `key`; empty when missing |
| `keyslist d key ?key ...?` | `dictkeyslist` | `dicts list` | The values of the keys, as a list |
| `update varName key lambda` | `dictupdate` | `dicts update` | Replace the value of `key` in the dict variable with `lambda(value)`; does nothing when the key is missing |

The last argument of `get` is always the default value.

```tcl
set d {user {name ana age 30}}

dictget $d user name -                      ;# ana
dictget $d user email none                  ;# none
dicts get $d user age 0                     ;# 30
dictmap $d user {{u} {dict get $u name}}    ;# ana
dictkeyslist {a 1 b 2 c 3} a c              ;# 1 3

set counter {n 1}
dictupdate counter n {{v} {expr {$v + 1}}}  ;# counter is now {n 2}
```

## assert

Commands live in `::tools::assert` and are exported:

```tcl
namespace import ::tools::assert::*
```

| Command | Fails when |
|---|---|
| `assert expr ?msg?` | `expr` (evaluated in the caller) is false |
| `assert-true bool ?msg?` | `bool` is false |
| `assert-false bool ?msg?` | `bool` is true |
| `assert-eq v1 v2 ?msg?` | `v1 != v2` |
| `assert-ne v1 v2 ?msg?` | `v1 == v2` |
| `assert-empty v ?msg?` | `v` is not empty |
| `assert-non-empty v ?msg?` | `v` is empty |
| `fail ?msg?` | always |

A failure raises an error. The default message is `Assertion failed`; the
`-eq`, `-ne`, `-empty` and `-non-empty` variants add the values to it.

```tcl
assert {[llength $items] == 3}
assert-eq [$user prop name] ana "user name"
# error: Assertion failed: expected bob == ana is false - user name
```

## props

`::tools::props::Props` is a TclOO base class for objects whose state is a
set of named properties. It is the base of `Request` and `Response` in the
request package.

### Declaring a class

The constructor takes the names of the allowed props. Using any other prop
is an error. A `Props` created **without** names allows any prop.

```tcl
oo::class create User {
    superclass ::tools::props::Props

    constructor {args} {
        next id name email active tags meta
        my props {*}$args
    }
}

set u [User new id 1 name ana active yes tags {a b}]
$u prop name          ;# ana
$u prop phone 1       ;# error: prop phone not allowed to ::User
```

To allow new props after construction, pass `-permits-new` to the
constructor (`next id name -permits-new`), or call `my permits_new_props`.
`pemits_new_props` is a deprecated spelling that still works.

### Reading and writing

| Method | Description |
|---|---|
| `prop name ?value?` | Get, or set and return, a prop. A prop never set is empty. |
| `props ?name value ...?` | Without args, all props as a dict. With args, set them and return the object. |
| `propdef name default` | The prop, or `default` when it is empty |
| `present name` | `1` when the prop is not empty |
| `bool name` | `1` when the prop is a Tcl true value (`1`, `true`, `yes`, `on`) |
| `to_dict` | All props as a dict |
| `from_dict d` | Set the allowed props found in `d` and ignore other keys; returns the object |

```tcl
$u bool active            ;# 1
$u present email          ;# 0
$u propdef email none     ;# none
$u props email ana@x.com  ;# returns $u
```

### Transforming

| Method | Description |
|---|---|
| `propmap name lambda` | Return `lambda(value)` without changing the prop |
| `propapply name lambda` | Set the prop to `lambda(value)` |
| `updatemap name ?name ...? lambda` | `propapply` on several props; returns the object |
| `propmerge name values` | Append `values` to a list prop |
| `proplist name cmd ?args?` | List commands on a prop: `length`, `search query`, `map lambda`, `filter lambda`, `filtermap filter map` |
| `propdict name cmd ?args?` | Dict commands on a prop: `exists key`, `get key ?default?`, `size`, `set key ?key ...? value` |

```tcl
$u propapply id {{i} {expr {$i + 1}}}           ;# id is 2
$u propmap name {{n} {string toupper $n}}       ;# ANA (name is still ana)
$u propmerge tags {c}                           ;# tags is {a b c}
$u proplist tags map {{t} {string toupper $t}}  ;# A B C
$u proplist tags length                         ;# 3

$u prop meta {a 1}
$u propdict meta set b 2
$u propdict meta get z def                      ;# def
```

### JSON

`to_json` returns a dict with the props (`data`) and a type template
(`tpl`), ready for [sjson](https://github.com/mobilemindtech/tcl-sjson):

```tcl
# {prop json-name type}; types: int, float, str, bool
$u set_json_props {id ID int} {name NAME str} {active ACTIVE bool}

$u to_json
# data {ID 2 NAME ana email {} ACTIVE yes tags {a b c} meta {...}} tpl {ID int NAME str ACTIVE bool}

# only the props configured with set_json_props
$u set_only_json_props
set j [$u to_json]
# data {ID 2 NAME ana ACTIVE yes} tpl {ID int NAME str ACTIVE bool}

::sjson::encode dict [dict get $j data] -tpl [dict get $j tpl]
# {"ID": 2, "NAME": "ana", "ACTIVE": true}
```

## tcldoc

`tcldoc.tcl` generates a Markdown reference from the comments above
`proc`, `method` and `constructor` definitions and from `interp alias`
lines. `Documentation.md` is generated with it.

```sh
tclsh tcldoc.tcl --sources /path/to/project --doc /path/to/project/Documentation.md
tclsh tcldoc.tcl --help
```

| Option | Description |
|---|---|
| `--sources dir` | Directory with the `.tcl` files |
| `--doc file` | Markdown file to write |
| `--help` | Show the usage |

Comment format:

```tcl
# Get value from dict. Last 'key' is the default value
#
# <code>
# dictget {a {b 1}} a b 0
# </code>
#
# @param d The dict
# @param args Keys and the default value
# @return Value or default value
proc get {d args} { ... }
```

`tcldoc.tcl` skips itself when it scans its own directory. Sourcing it does
not run it; only `tclsh tcldoc.tcl ...` does.

## Tests

```sh
tclsh tests/all.tcl
```

The runner works from any directory, writes temporary files outside the
sources, and exits with status 1 when a test fails.

## License

See [LICENSE](LICENSE).
