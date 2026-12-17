import Lake
open Lake DSL

package LeanCiTest

@[default_target] lean_lib Demo
@[default_target] lean_lib Mismatch
@[default_target] lean_lib BadSorry
@[default_target] lean_lib BadPrivateSorry
@[default_target] lean_lib BadAxiom
@[default_target] lean_lib BadNativeDecide
