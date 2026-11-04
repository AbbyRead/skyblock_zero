# Terms Used in This Documentation

Flow, Luanti, and formspecs each have their own vocabulary, and a few words (such as "flow") are used for more than one thing. This page lists what each term means in this documentation.

| Term | Meaning |
| --- | --- |
| Form | A menu made with flow, created with `flow.make_gui()` and shown with `form:show()`, see [Getting Started](getting-started.md). This documentation does not call it a "gui". |
| Formspec | Luanti's own text format for menus. Flow generates formspecs for you. |
| Element | One part of a form, such as a label, a button, or a box. Elements are made with the functions in `flow.widgets` (the name of that table is the only place "widget" is used), see [Functional Elements](functional-elements.md) and [Layout Elements](layout-elements.md). |
| Build function | The function you pass to `flow.make_gui()`. It returns the elements of the form and is called every time the form is drawn, see [The Build Function](getting-started.md#the-build-function). |
| Root element | The element that the build function returns, which holds everything else in the form. |
| Container | An element that holds other elements. [`gui.Container`](layout-elements.md#guicontainer) is the one whose elements you place yourself with `x` and `y`, see [Manual Positioning](manual-positioning.md). |
| Layout element | An element that arranges the elements inside it, such as `gui.VBox`, `gui.HBox`, and `gui.Stack`, see [Layout Elements](layout-elements.md). |
| Flow | The mod. [`gui.Flow`](layout-elements.md#guiflow) (written with the `gui.` prefix) is an element of the mod that wraps its children onto new rows. |
| `ctx` | The context table of a form, see [Getting Started](getting-started.md). |
