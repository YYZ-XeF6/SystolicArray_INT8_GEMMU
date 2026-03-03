`define ID_WIDTH 2
`define ADDR_WIDTH 4
`define DATA_WIDTH 8
`define WEIGHT_WIDTH 8
`define SIZE_LOG 2
`define OUTPUT_WIDTH `DATA_WIDTH+`WEIGHT_WIDTH+`SIZE_LOG

`define SIZE 4
`define ROW_SIZE `SIZE
`define COLUMN_SIZE `SIZE

`define DATA_BUFFER
// defined for 1*4 buffer
// undefined for 4*4 buffer

`define WEIGHT_IDX
// defined for weight buffer index from inner timer
// undefined for weight buffer index from ctrl

`define DATA_IDX
// defined for data buffer index from inner timer
// undefined for data buffer index from ctrl