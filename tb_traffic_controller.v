 `timescale 1ns / 1ps

module tb_traffic_controller;

    reg        clk;
    reg        reset;
    reg        ped_btn;
    reg  [1:0] emergency_dir;
    wire [2:0] ns_light;
    wire [2:0] ew_light;
    wire       ped_walk;

    // Instantiate the Unit Under Test (UUT)
    traffic_controller #(
        .GREEN_TIME(6),
        .YELLOW_TIME(2),
        .PED_TIME(4)
    ) uut (
        .clk(clk),
        .reset(reset),
        .ped_btn(ped_btn),
        .emergency_dir(emergency_dir),
        .ns_light(ns_light),
        .ew_light(ew_light),
        .ped_walk(ped_walk)
    );

    // 10ns clock period (100 MHz)
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Automated safety monitor
    always @(posedge clk) begin
        if (!reset) begin
            if (ns_light[0] && ew_light[0])
                $display("SAFETY ERROR at %0t: Both NS and EW are GREEN!", $time);
            if (ped_walk && (ns_light[0] || ew_light[0]))
                $display("SAFETY ERROR at %0t: Pedestrian WALK active during GREEN light!", $time);
        end
    end

    // Helper display for readable console logs
    function [47:0] light_name(input [2:0] l);
        case (l)
            3'b100:  light_name = "RED   ";
            3'b010:  light_name = "YELLOW";
            3'b001:  light_name = "GREEN ";
            default: light_name = "ERR   ";
        endcase
    endfunction

    initial begin
        // Optional: dump waveforms for GTKWave / EDA Playground
        $dumpfile("traffic_wave.vcd");
        $dumpvars(0, tb_traffic_controller);

        $monitor("t=%03t ns | rst=%b ped_btn=%b emg=%b | NS=%s EW=%s PED=%b",
                 $time, reset, ped_btn, emergency_dir,
                 light_name(ns_light), light_name(ew_light), ped_walk);

        // 1. Initialize & Reset
        reset = 1;
        ped_btn = 0;
        emergency_dir = 2'b00;
        #20;
        reset = 0;

        // 2. Let one normal NS -> EW cycle run
        #160;

        // 3. Trigger Pedestrian button mid-cycle
        ped_btn = 1;
        #10;
        ped_btn = 0;
        #120;

        // 4. Trigger East-West Emergency Vehicle Override while NS is green
        emergency_dir = 2'b10;
        #60;

        // 5. Clear Emergency Vehicle
        emergency_dir = 2'b00;
        #100;

        $display("Simulation completed successfully.");
        $finish;
    end

endmodule