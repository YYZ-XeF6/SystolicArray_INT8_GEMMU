`define ADDR_WIDTH 4
`define DATA_WIDTH 8
`define WEIGHT_WIDTH 8
`define OUTPUT_WIDTH 18

`define ROW_NUM 4
`define COLUMN_NUM 4

`define DATA_BUFFER
// defined for 1*4 buffer
// undefined for 4*4 buffer

`define WEIGHT_IDX
// defined for weight buffer index from inner timer
// undefined for weight buffer index from ctrl

`define DATA_IDX
// defined for data buffer index from inner timer
// undefined for data buffer index from ctrl