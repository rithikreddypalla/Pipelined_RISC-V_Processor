//   2'b00 = Strongly Not-Taken  (SNT)
//   2'b01 = Weakly   Not-Taken  (WNT)
//   2'b10 = Weakly   Taken      (WT)
//   2'b11 = Strongly Taken      (ST)

module branch_predictor(
    input wire        clk,
    input wire        reset,
    input wire [6:0]  opcode_IF,
    output wire       predict_taken,
    input wire        update_en,
    input wire        actual_taken
);

    reg [1:0] counter;

    wire is_branch_IF = (opcode_IF == 7'b1100011);

    assign predict_taken = is_branch_IF & counter[1];

    //start with weakly not-taken (01)
    initial 
    begin
        counter = 2'b01;
    end

    always @(posedge clk) 
    begin
        if (reset)
            counter <= 2'b01;
        else if (update_en) 
        begin
            if (actual_taken) 
            begin
                if (counter != 2'b11)
                    counter <= counter + 2'b01;// if 10, 10+01 = 11; if 01, 01+01 = 10
            end
            else 
            begin
                if (counter != 2'b00)
                    counter <= counter - 2'b01;// if 10, 10-01 = 01; if 01, 01-01 = 00
            end
        end
    end

endmodule
