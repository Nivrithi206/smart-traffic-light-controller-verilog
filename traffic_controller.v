
////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer:
//
// Create Date:    11:07:23 12/22/26
// Design Name:    
// Module Name:    traffic_controller
// Project Name:   
// Target Device:  
// Tool versions:  
// Description:
//
// Dependencies:
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
////////////////////////////////////////////////////////////////////////////////
`timescale 1ns / 1ps

module traffic_controller #(
    parameter GREEN_TIME  = 10,  // Clock cycles for normal green (scale up for FPGA)
    parameter YELLOW_TIME = 3,   // Clock cycles for yellow clearance
    parameter PED_TIME    = 6    // Clock cycles for pedestrian walk
)(
    input  wire       clk,
    input  wire       reset,           // Active-high synchronous reset
    input  wire       ped_btn,         // Pedestrian crossing request button
    input  wire [1:0] emergency_dir,   // 00: None, 01: NS emergency, 10: EW emergency
    output reg  [2:0] ns_light,        // {Red, Yellow, Green}
    output reg  [2:0] ew_light,        // {Red, Yellow, Green}
    output reg        ped_walk         // 1 = WALK, 0 = DON'T WALK
);

    // State Encoding
    localparam [2:0] S_NS_GREEN  = 3'd0,
                     S_NS_YELLOW = 3'd1,
                     S_EW_GREEN  = 3'd2,
                     S_EW_YELLOW = 3'd3,
                     S_PED_WALK  = 3'd4,
                     S_EMERG_NS  = 3'd5,
                     S_EMERG_EW  = 3'd6;

    // Light Constants
    localparam [2:0] RED    = 3'b100,
                     YELLOW = 3'b010,
                     GREEN  = 3'b001;

    reg [2:0] state, next_state;
    reg [7:0] timer;       // Cycle counter
    reg       ped_req;     // Latched pedestrian request

    // ---------------------------------------------------------
    // 1. Sequential Logic: State Register, Timer, and Ped Latch
    // ---------------------------------------------------------
    always @(posedge clk) begin
        if (reset) begin
            state   <= S_NS_GREEN;
            timer   <= 8'd0;
            ped_req <= 1'b0;
        end else begin
            // Latch pedestrian button press until served
            if (ped_btn)
                ped_req <= 1'b1;
            else if (state == S_PED_WALK)
                ped_req <= 1'b0;

            // Update state and reset timer on state change
            if (state != next_state) begin
                state <= next_state;
                timer <= 8'd0;
            end else begin
                timer <= timer + 8'd1;
            end
        end
    end

    // ---------------------------------------------------------
    // 2. Combinational Logic: Next-State Transitions
    // ---------------------------------------------------------
    always @(*) begin
        next_state = state;

        case (state)
            S_NS_GREEN: begin
                if (emergency_dir == 2'b01)
                    next_state = S_EMERG_NS;       // Already NS green, hold in emergency
                else if (emergency_dir == 2'b10)
                    next_state = S_NS_YELLOW;      // Safely clear NS before giving EW emergency
                else if (timer >= GREEN_TIME - 1)
                    next_state = S_NS_YELLOW;
            end

            S_NS_YELLOW: begin
                if (timer >= YELLOW_TIME - 1) begin
                    if (emergency_dir == 2'b10)
                        next_state = S_EMERG_EW;
                    else if (emergency_dir == 2'b01)
                        next_state = S_EMERG_NS;
                    else if (ped_req)
                        next_state = S_PED_WALK;
                    else
                        next_state = S_EW_GREEN;
                end
            end

            S_EW_GREEN: begin
                if (emergency_dir == 2'b10)
                    next_state = S_EMERG_EW;       // Already EW green, hold in emergency
                else if (emergency_dir == 2'b01)
                    next_state = S_EW_YELLOW;      // Safely clear EW before giving NS emergency
                else if (timer >= GREEN_TIME - 1)
                    next_state = S_EW_YELLOW;
            end

            S_EW_YELLOW: begin
                if (timer >= YELLOW_TIME - 1) begin
                    if (emergency_dir == 2'b01)
                        next_state = S_EMERG_NS;
                    else if (emergency_dir == 2'b10)
                        next_state = S_EMERG_EW;
                    else if (ped_req)
                        next_state = S_PED_WALK;
                    else
                        next_state = S_NS_GREEN;
                end
            end

            S_PED_WALK: begin
                if (emergency_dir == 2'b01)
                    next_state = S_EMERG_NS;
                else if (emergency_dir == 2'b10)
                    next_state = S_EMERG_EW;
                else if (timer >= PED_TIME - 1)
                    next_state = S_NS_GREEN;
            end

            S_EMERG_NS: begin
                if (emergency_dir == 2'b00)
                    next_state = S_NS_GREEN;       // Resume normal cycle once cleared
                else if (emergency_dir == 2'b10)
                    next_state = S_NS_YELLOW;
            end

            S_EMERG_EW: begin
                if (emergency_dir == 2'b00)
                    next_state = S_EW_GREEN;       // Resume normal cycle once cleared
                else if (emergency_dir == 2'b01)
                    next_state = S_EW_YELLOW;
            end

            default: next_state = S_NS_GREEN;
        endcase
    end

    // ---------------------------------------------------------
    // 3. Combinational Logic: Moore Outputs
    // ---------------------------------------------------------
    always @(*) begin
        // Safe defaults
        ns_light = RED;
        ew_light = RED;
        ped_walk = 1'b0;

        case (state)
            S_NS_GREEN,
            S_EMERG_NS: begin
                ns_light = GREEN;
                ew_light = RED;
            end

            S_NS_YELLOW: begin
                ns_light = YELLOW;
                ew_light = RED;
            end

            S_EW_GREEN,
            S_EMERG_EW: begin
                ns_light = RED;
                ew_light = GREEN;
            end

            S_EW_YELLOW: begin
                ns_light = RED;
                ew_light = YELLOW;
            end

            S_PED_WALK: begin
                ns_light = RED;
                ew_light = RED;
                ped_walk = 1'b1;
            end

            default: begin
                ns_light = RED;
                ew_light = RED;
                ped_walk = 1'b0;
            end
        endcase
    end

endmodule