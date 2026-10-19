# Recent Backwards Incompatibilities

Sometimes backwards incompatibilities are necessary to either fix bugs in formspec_ast or for implementing new formspec features.

## April 2023

- The `current_tab` value of tabheader elements is now parsed as a number.

## February 2022

- The value of scrollbars is now a number instead of a string.
- The `item`, `listelem`, and `caption` fields are now `items`, `listelems`, and `captions`. The old names still work when unparsing formspecs for now but are no longer used when parsing formspecs.

## March 2021

- The `index_event` value for `dropdown` is now a boolean instead of a string.

## February 2021

- The `close_on_enter` value for `field_close_on_enter` is now a boolean instead of a string.
- The `frame_count`, `frame_duration` and `frame_start` values in `animated_image` are now numbers.

## September 2020

- The `style[]` element has a `selectors` field instead of `name`. Using `name` when unparsing formspecs still works, however parsed formspecs always use `selectors`.
