# Compatibility

STubes does **not** implement its own way of letting nodes accept tubed items. The preferred way for a node to accept STubes items is using pipeworks, but there will be other ways in the future.

| Name | Status | Notes |
| ---- | ------ | ----- |
| **Pipeworks** | Fully compatible | Recommended way to make receivers for STubes. Even supports item input to pipeworks tubes. |
| Tubelib | Not compatible | PRs welcome. Upstream was unsure if there is demand. |
| Others? | Not compatible | Let upstream know if there is anything else worth adding to this table. |

The library has an API that should make it easy for other mods to be compatible with it. See `stube.register_receiver_type` and the `stube.ReceiverTypeDef` class in [receiver_types.lua](../receiver_types.lua).
