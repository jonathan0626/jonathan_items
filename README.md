<picture>
  <source media="(max-width: 640px)" srcset="./docs/images/cover-mobile.webp">
  <img src="./docs/images/cover.webp" width="100%" alt="Item Packs · FiveM">
</picture>

Preview an ESX reward pack before opening it. Players can check quantities, search larger kits and close the panel without spending the pack. The server handles the exchange when they confirm.

<p align="center">
  <a href="#install">Install</a> &nbsp;·&nbsp;
  <a href="#packs">Packs</a> &nbsp;·&nbsp;
  <a href="#configure">Configure</a> &nbsp;·&nbsp;
  <a href="#verify">Verify</a>
</p>

<p align="center">
  <picture>
    <source media="(max-width: 640px)" srcset="./docs/images/preview-mobile.webp">
    <img width="100%" src="./docs/images/preview.webp" alt="Starter kit preview in Traditional Chinese showing all eleven rewards and their quantities">
  </picture>
</p>

## Install

1. Copy the resource to `resources/[local]/jonathan_items` on a FiveM server running ESX Legacy.
2. Match the pack and reward IDs in [config.lua](config.lua) to your inventory. Register each enabled pack as a usable item with **automatic consumption disabled**. The resource removes one pack on confirmation.
3. Start the inventory bridge and ESX before this resource.

   ```cfg
   ensure es_extended
   ensure jonathan_items
   ```

The inventory bridge must support synchronous ESX `getInventoryItem`, `canCarryItem`, `addInventoryItem` and `removeInventoryItem` calls. The included packs use custom item IDs. In particular, `money` and `WEAPON_*` entries are inventory items. Adapt them if your economy uses accounts or a separate weapon loadout.

## Packs

| Pack ID | Contents | Reward types |
| --- | --- | ---: |
| `newbie_pack` | Starter food, tools and supplies | 11 |
| `house_pack` | Building components and furniture | 23 |
| `love_pack_a` | Survival points and candy | 2 |
| `love_pack_b` | Survival points and mints | 2 |
| `old_pack` | Returning player equipment and meals | 6 |

**Controls** · Use a pack from inventory. Search appears for packs with more than 12 entries. Press **Esc** to clear a search or close the panel. A submitted claim continues even if the panel closes.

<details>
<summary>Original in-game screenshot</summary>

<img src="./docs/images/original.png" width="100%" alt="Original horizontal starter pack menu">

The original screenshot inspired the supply case artwork. The preview above shows the redesigned panel using the current configuration, including the hot dog entry.

</details>

## Configure

Set `Config.PreviewSeconds` to change the two-minute timeout. Set `Config.UseNUI = false` to redeem directly with an ESX notification.

| Pack type | On confirmation |
| --- | --- |
| `all` | Deliver every listed entry, checking capacity as each is added. |
| `random` | Check that any possible outcome fits, then draw and deliver one entry using integer weights. |
| `vehicle` | Register one configured vehicle directly in the player's garage. |

<details>
<summary>Weighted pack example</summary>

Add this entry inside `Config.ComboPacks` and register `trail_pack` in your inventory. The server draws bread three times as often as water.

```lua
['trail_pack'] = {
    packLabel = '旅途補給',
    type = 'random',
    items = {
        { item = 'bread', label = '麵包', count = 2, chance = 3 },
        { item = 'water', label = '水', count = 1, chance = 1 },
    },
},
```

The interface uses local [SVG icons](html/icons.svg). Add mappings in [icons.js](html/icons.js). Unknown items display a parcel.

</details>

<details>
<summary>Garage integration and recovery</summary>

Vehicle packs are optional and disabled in the supplied catalogue. They require `oxmysql` and a compatible `owned_vehicles` table with `owner`, a unique `plate`, `vehicle` JSON and `stored`. A vehicle pack uses `vehicles = { name = 'adder', label = 'Adder' }`. The server sets the model and plate. Test the resulting record with your garage before enabling it.

The [inventory adapter](server/inventory.lua) tracks counts and attempts to reverse partial changes. Use stackable items without per-instance metadata. Inventory changes and SQL writes are separate operations. Review server logs if a refund fails or a player disconnects during a failed database write.

</details>

## Verify

Run with Lua 5.4 and Node.js 20 or later from the resource directory.

```sh
lua tests/run.lua
node --test tests/nui.test.cjs
```

These tests simulate ESX, database responses and NUI callbacks. Before deployment, verify the real inventory bridge with a full bag, a cancelled preview, a successful claim and a resource restart.

<p align="center">
  <a href="https://github.com/jonathan0626#fivem-scripts"><picture><source media="(max-width: 720px)" srcset="./docs/images/j-tech/all-mobile.svg"><img width="100%" src="./docs/images/j-tech/all.svg" alt="J-Tech Scripts — All 12 FiveM scripts"></picture></a><br>
  <a href="https://github.com/jonathan0626/jonathan_storage"><picture><source media="(max-width: 720px)" srcset="./docs/images/j-tech/storage-mobile.svg"><img width="33.33%" src="./docs/images/j-tech/storage.svg" alt="Linked Storage — One safe, many sites"></picture></a><a href="https://github.com/jonathan0626/jonathan_afk"><picture><source media="(max-width: 720px)" srcset="./docs/images/j-tech/afk-mobile.svg"><img width="33.33%" src="./docs/images/j-tech/afk.svg" alt="AFK Rewards — Timed payouts"></picture></a><a href="https://github.com/jonathan0626/jonathan_totem"><picture><source media="(max-width: 720px)" srcset="./docs/images/j-tech/totem-mobile.svg"><img width="33.33%" src="./docs/images/j-tech/totem.svg" alt="Revival Totem — Automatic revival"></picture></a>
</p>
