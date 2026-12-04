package provide tools 1.0

namespace eval tools {}

apply {{dir} {
  foreach f {assert.tcl dicts.tcl lists.tcl props.tcl} {
    uplevel #0 [list source [file join $dir $f]]
  }
}} [file dirname [file normalize [info script]]]