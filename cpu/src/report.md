# Timing Analysis Report (RUN_2026-04-23_13-21-08)

## 1) Scope da doc

- `runs/RUN_2026-04-23_13-21-08/55-openroad-stapostpnr/summary.rpt`
- `runs/RUN_2026-04-23_13-21-08/55-openroad-stapostpnr/max_ss_100C_1v60/{max.rpt,min.rpt,violator_list.rpt,clock.rpt}`
- `runs/RUN_2026-04-23_13-21-08/12-openroad-staprepnr/summary.rpt`
- `src/{task.md,plan.md,riscv_cpu_core_v2.v,riscv_multiplier.v,hazard_detection.v,cpu_constraints.sdc}`
- `config.json`

## 2) Ket qua tong quan

- Post-PNR (`55-openroad-stapostpnr`) rat xau:
  - Setup WNS: `-7.896 ns` (corner `max_ss_100C_1v60`)
  - Setup TNS: `-12274.14 ns`
  - Setup violations: `12374`
  - Hold WNS: `-0.713 ns`
  - Hold TNS: `-18.55 ns`
  - Max cap violations: `375`
  - Max slew violations: `6012`
- Pre-PNR (`12-openroad-staprepnr`) da xau san:
  - Setup WNS: `-6.5135 ns` (nom_ss)
  - Setup TNS: `-5020.47 ns`
- Nghia la van de chinh khong phai do route, ma la do logic/constraint ngay tu netlist synthesis + target qua cao.

## 3) Root cause chinh

### 3.1 Critical path van nam trong multiplier

- Worst setup path:
  - Startpoint: `_53782_/Q` = `multiplier_unit.b_hi[2]`
  - Endpoint: `_53583_/D` = `multiplier_unit.pp_hh_e15_q[14]`
  - Corner: `max_ss_100C_1v60`
  - Slack: `-7.895965 ns`
- Path nay cho thay to hop trong multiplier van rat sau, du da tach E1.5:
  - Van con chain gate dai giua register `b_hi[]` -> logic pp -> register `pp_hh_e15_q[]`.
  - Fix 10/11 giam duoc mot phan nhung chua du de dat 6ns.

### 3.2 Target clock dang bi ep 6ns (khong phai 7ns)

- `config.json` de `CLOCK_PERIOD: 7.0`, nhung flow dang dung `src/cpu_constraints.sdc`.
- Trong `cpu_constraints.sdc`: `set clk_period 6.0`.
- Trong signoff clock report:
  - `Period: 6.000000`
  - `report_clock_min_period: period_min = 13.90 ns (fmax ~ 71.96 MHz)`
- Ket luan: thiet ke hien tai chi dang gan `~72MHz` o PVT xau, trong khi yeu cau signoff dang la `166MHz`.

### 3.3 Hold violations tap trung o duong vao memory response

- Worst hold path:
  - `dcache_rdata[2]` -> `_54531_/D`, slack `-0.713 ns`
- Nhieu hold vio cung nhom:
  - `dcache_rdata[*]`, `imem_rdata[*]`, `dcache_ready`
- Day la nhom input-port -> flop, thuong can:
  - model `set_input_delay -min/-max` dung theo external memory timing,
  - hoac them input register/synchronization phu hop interface.

### 3.4 DRC timing pressure rat cao (slew/cap)

- `max_ss`: slew vio `6012`, cap vio `373`.
- `cpu_constraints.sdc` dang rat chat:
  - `set_max_transition 0.5`
  - `set_max_fanout 15`
  - `set_max_capacitance 0.15`
- Voi sky130 + block nay, bo constraint nay + target 6ns lam tool phai chen qua nhieu buffer nhung van khong dat setup.

## 4) Vi sao cac fix vua roi thay doi it

- Cac fix trong `task.md/plan.md` dung huong (flatten mux, split multiplier, predict branch), nhung:
  - bottleneck hien tai la closure o muc physical + objective khong thuc te (6ns),
  - duong multiplier con qua sau so voi budget 6ns,
  - hold I/O va slew/cap violations lon lam backend khong on dinh.

## 5) De xuat fix theo thu tu uu tien

### Priority A (bat buoc)

1. Dong bo target clock:
   - Chon 1 gia tri nhat quan cho `config.json` va `cpu_constraints.sdc`.
   - De xac thuc regression, nen bat dau tu `12~14ns`, sau do ha dan.
2. Chot lai objective:
   - Neu muc tieu cuoi la 6ns, can redesign multiplier manh hon (khong chi retime nhe).

### Priority B (setup closure)

1. Tang them pipeline cho multiplier:
   - Tach tiep E1.5 (vi du 17x17 -> 9x9 chunks hoac pipeline partial-product tree them 1 stage).
   - Hoac chuyen sang iterative multiplier (multi-cycle) neu chap nhan CPI.
2. Kiem tra lai duong `is_mul_wb` va cac cone fanout lon sau PNR:
   - report fanout/slew cho nets quanh `multiplier_unit.b_hi[*]`, `pp_hh_e15_q[*]`.

### Priority C (hold + interface constraints)

1. Bo sung `set_input_delay -min` va `-max` rieng cho `imem_*`, `dcache_*` theo timing memory thuc.
2. Neu memory la async/khac domain:
   - can CDC/synchronizer hoặc false-path/multicycle dung ban chat.

### Priority D (DRC pressure)

1. Lam bot aggressive constraint de flow hoi tu:
   - `set_max_transition` tu `0.5` -> `0.8~1.2` (thu nghiem)
   - `set_max_fanout` tu `15` -> `20`
2. Sau khi setup/hold co xu huong hoi tu, moi tighten dan.

## 6) Action checklist de chay vong tiep

- [ ] Chinh lai `cpu_constraints.sdc` cho target thuc te (de xac thuc).
- [ ] Chay lai flow va so sanh `12-openroad-staprepnr` truoc khi vao PNR.
- [ ] Neu WNS setup van <-3ns o staprepnr: dung optimize backend, quay lai RTL multiplier.
- [ ] Tao report fanout/slew rieng cho cone multiplier.
- [ ] Chot model timing interface memory (`-min/-max`) de don hold false pessimism.

## 7) Luu y

- Tab `summary copy.rpt` dang mo trong IDE nhung khong ton tai trong run folder hien tai (khong tim thay file tren disk).
