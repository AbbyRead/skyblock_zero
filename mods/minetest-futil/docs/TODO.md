# TODO

Small TODOs also remain next to the code they concern (search for `TODO`).

- `minetest/vector.lua`: `futil.random_unit_vector_in_solid_angle(theta, direction)` was started but never finished, and was removed from the source. It was meant to return a random unit vector within the solid angle `theta` around `direction`. The sketch below builds the vector around the z axis and was evidently meant to rotate it onto `direction`; that part (`...`) was never written. Based on <https://math.stackexchange.com/a/205589>.

  ```lua
  function futil.random_unit_vector_in_solid_angle(theta, direction)
      local z = m_random() * (1 - m_cos(theta)) - 1
      local phi = m_random() * 2 * m_pi
      local z2 = (1 - z*z) ^ 0.5
      local ruv = v_new(z2 * m_cos(phi), z2 * m_sin(phi), z)
      direction = direction:normalize()
      ...
  end
  ```

- `minetest/object.lua`: `get_collision_boxes` does not re-orient boxes for nodes with `paramtype2 = "facedir"`. As a result `futil.is_on_ground` can misreport when a player stands on rotated nodes with complex collision boxes.
- `data_structures/point_search_tree.lua`: read <https://arxiv.org/abs/1410.5420> and incorporate it if applicable.
