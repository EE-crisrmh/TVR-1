# buck-converter (demo board)

a small 3.3 v regulator board, used as the example for the kicad workflow.

- input: 2.7 to 5.5 v on j1. do not connect a 2s or 3s lipo, it is over the limit.
- output: 3.3 v, 200 ma max, on j2.
- red led = input power, green led = 3.3 v output.

note: the regulator (ti tps79333) is a linear ldo, not a switching buck. the name is kept from the original project.
