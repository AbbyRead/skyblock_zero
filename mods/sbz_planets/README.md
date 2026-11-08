# sbz_planets

**`sbz_planets` is the mapgen mod for Skyblock Zero**, implementing its planet-based world generation system. It is inspired by [Pandorabox's Planetoids](https://github.com/pandorabox-io/planetoids) and replaces Luanti's default mapgen with `singlenode` generation.

It handles the creation and management of planets, including their biomes, terrain, nodes, orbs, and rings.

## Features

- Registers custom stone and water mapgen aliases.
- Loads planet-related systems, including biomes, snowballs, player management, and teleportation.
- Registers planet generation scripts for procedural world generation.
- Supports different planet types and ring configurations.
- Provides a global `getplanet()` debugging utility for inspecting generated planets, including their IDs, positions, boundaries, types, and ring status.

## Overview

`sbz_planets` provides the infrastructure for generating, managing, and exploring procedurally placed planets in Skyblock Zero.
