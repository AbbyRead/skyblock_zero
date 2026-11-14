# Design Notes

## How does it work?

There is no way to decide which slots are part of the hotbar in Luanti, so this mod shifts the items in your inventory instead. The width of the inventory is assumed to be your hotbar size.

## Mobile

A custom button would suit this best, but that does not seem possible in Luanti. At the very least there should be something in the inventory menu. There are many inventory mods, and supporting all of them would be difficult.

## Why the `controls` mod is a hard dependency

ContentDB has no "strongly suggested dependency", so the mod is meant to work out of the box instead of doing nothing by default like a library. Games that use this mod may change that. It also avoids reinventing the wheel.
