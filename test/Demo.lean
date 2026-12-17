namespace Demo
theorem add_comm' (a b : Nat) : a + b = b + a := Nat.add_comm a b
theorem em' (p : Prop) : p ∨ ¬p := Classical.em p
private theorem helper : 1 + 1 = 2 := rfl
end Demo
