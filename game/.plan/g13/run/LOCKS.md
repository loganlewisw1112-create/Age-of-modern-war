# File locks (ORCH only). One owner per file at a time.

| Slice | Owner | Files / regions |
|---|---|---|
| - | ORCH | everything else, including practice13.gd, network13.gd, main.gd, understrike_floor11.gd (free again), the portal art, all git writes |
| 1 | fx16 (from fx15) | tools/art/g13_floor_portal*.gd, g13_portal_sprites.gd, assets/art/g13_portal/, docs/g13/portal/, docs/g13/contact/floors/floor_portal* |
| 1 | fx11 | sim/systems/trips13.gd, tests/test_trips13.gd (from fx9, done) |
| 1 | fx11 | sim/systems/{network13,links13,practice13}.gd, understrike_works11.gd (portal completion only), presentation/hud/network_page13.gd, docs/g13/*.md (reason for units_hash), tests/test_{network13,links13,practice13,save13,orders13}.gd; trips13.gd only after fx9 posts done |
| 1 | fx13 (from fx11) | sim/systems/trips13.gd, links13.gd, network13.gd, network_page13.gd, tests/test_trips13.gd, test_links13.gd, test_network13.gd |
