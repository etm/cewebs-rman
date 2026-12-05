# CEWebS RMan

The report manager: shows the reports of services. It uses the data of the AMan, so both have to run on the same
server, as the same user.

```sh
cewebs-rman new rman aman   # scaffold a server, aman is the directory of the AMan
rman/rman start             # port 9022
```

The directory of the AMan is in `rman/rman.conf`.

See the README of `cewebs-transformationengine` for how all parts of CEWebS work together.

## License

GPL-3.0-or-later, see LICENSE.GPL.
