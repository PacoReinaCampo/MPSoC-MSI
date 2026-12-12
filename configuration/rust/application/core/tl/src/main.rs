// Copyright (c) 2020-2024 by the author(s)                                      //
//                                                                               //
// Permission is hereby granted, free of charge, to any person obtaining a copy  //
// of this software and associated documentation files (the "Software"), to deal //
// in the Software without restriction, including without limitation the rights  //
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     //
// copies of the Software, and to permit persons to whom the Software is         //
// furnished to do so, subject to the following conditions:                      //
//                                                                               //
// The above copyright notice and this permission notice shall be included in    //
// all copies or substantial portions of the Software.                           //
//                                                                               //
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    //
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      //
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   //
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        //
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, //
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     //
// THE SOFTWARE.                                                                 //
//                                                                               //
// ============================================================================= //
// Author(s):                                                                    //
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           //
//                                                                               //
///////////////////////////////////////////////////////////////////////////////////

use core_library_tl::code::peripheral_design::*;

fn main() {
    let mut invalid = Config::default();
    invalid.masters = 0;
    assert!(Model::new(invalid).is_err());

    let mut model = Model::new(Config::default()).expect("valid configuration");

    let mut initiators: [InitiatorInput; 2];
    let mut targets: [TargetInput; 2];
    let mut master: [InitiatorOutput; 2] = [InitiatorOutput::default(); 2];
    let mut preview_master: [InitiatorOutput; 2] = [InitiatorOutput::default(); 2];
    let mut target: [TargetOutput; 2] = [TargetOutput::default(); 2];
    let mut preview_target: [TargetOutput; 2] = [TargetOutput::default(); 2];
    // Reset and verify the routed transaction.
    initiators = [InitiatorInput::default(); 2];
    targets = [TargetInput::default(); 2];
    assert!(model
        .evaluate(
            true,
            &initiators[..],
            &targets[..],
            &mut preview_master[..],
            &mut preview_target[..],
        )
        .is_ok());
    assert!(model.tick(true, &initiators[..], &targets[..], &mut master[..], &mut target[..]).is_ok());
    assert_eq!(master, preview_master);
    assert_eq!(target, preview_target);
    initiators = [InitiatorInput::default(); 2];
    targets = [TargetInput::default(); 2];
    targets[0].enable = 0x1;
    targets[1].enable = 0x1;
    targets[0].base = 0x100;
    targets[1].base = 0x200;
    targets[0].mask = 0xffffff00;
    targets[1].mask = 0xffffff00;
    initiators[0].a_valid = 0x1;
    initiators[0].a_opcode = 0x4;
    initiators[0].a_size = 0x2;
    initiators[0].a_mask = 0xf;
    initiators[0].a_address = 0x204;
    initiators[0].d_ready = 0x1;
    targets[0].a_ready = 0x1;
    targets[1].a_ready = 0x1;
    targets[1].d_valid = 0x1;
    targets[1].d_opcode = 0x1;
    targets[1].d_size = 0x2;
    targets[1].d_data = 0x1234;
    assert!(model
        .evaluate(
            false,
            &initiators[..],
            &targets[..],
            &mut preview_master[..],
            &mut preview_target[..],
        )
        .is_ok());
    assert!(model.tick(false, &initiators[..], &targets[..], &mut master[..], &mut target[..]).is_ok());
    assert_eq!(master, preview_master);
    assert_eq!(target, preview_target);
    assert_eq!(master[0].a_ready, 0x1);
    assert!(model
        .evaluate(
            false,
            &initiators[..],
            &targets[..],
            &mut preview_master[..],
            &mut preview_target[..],
        )
        .is_ok());
    assert!(model.tick(false, &initiators[..], &targets[..], &mut master[..], &mut target[..]).is_ok());
    assert_eq!(master, preview_master);
    assert_eq!(target, preview_target);
    assert_eq!(target[1].a_valid, 0x1);
    assert_eq!(target[1].a_opcode, 0x4);
    assert_eq!(target[1].a_size, 0x2);
    assert_eq!(target[1].a_address, 0x204);
    assert_eq!(target[1].a_mask, 0xf);
    assert!(model
        .evaluate(
            false,
            &initiators[..],
            &targets[..],
            &mut preview_master[..],
            &mut preview_target[..],
        )
        .is_ok());
    assert!(model.tick(false, &initiators[..], &targets[..], &mut master[..], &mut target[..]).is_ok());
    assert_eq!(master, preview_master);
    assert_eq!(target, preview_target);
    assert_eq!(master[0].d_valid, 0x1);
    assert_eq!(master[0].d_opcode, 0x1);
    assert_eq!(master[0].d_size, 0x2);
    assert_eq!(master[0].d_data, 0x1234);
    assert_eq!(target[1].d_ready, 0x1);
    assert!(model
        .evaluate(
            false,
            &initiators[..],
            &targets[..],
            &mut preview_master[..],
            &mut preview_target[..],
        )
        .is_ok());
    assert!(model.tick(false, &initiators[..], &targets[..], &mut master[..], &mut target[..]).is_ok());
    assert_eq!(master, preview_master);
    assert_eq!(target, preview_target);
    assert_eq!(master[0].a_ready, 0x1);
    assert!(model
        .evaluate(
            false,
            &initiators[..],
            &targets[..],
            &mut preview_master[..],
            &mut preview_target[..],
        )
        .is_ok());
    assert!(model.tick(false, &initiators[..], &targets[..], &mut master[..], &mut target[..]).is_ok());
    assert_eq!(master, preview_master);
    assert_eq!(target, preview_target);
    assert_eq!(target[1].a_valid, 0x1);
    assert_eq!(target[1].a_opcode, 0x4);
    assert_eq!(target[1].a_size, 0x2);
    assert_eq!(target[1].a_address, 0x204);
    assert_eq!(target[1].a_mask, 0xf);
    // Reset and verify the response to an unmapped address.
    initiators = [InitiatorInput::default(); 2];
    targets = [TargetInput::default(); 2];
    assert!(model
        .evaluate(
            true,
            &initiators[..],
            &targets[..],
            &mut preview_master[..],
            &mut preview_target[..],
        )
        .is_ok());
    assert!(model.tick(true, &initiators[..], &targets[..], &mut master[..], &mut target[..]).is_ok());
    assert_eq!(master, preview_master);
    assert_eq!(target, preview_target);
    initiators = [InitiatorInput::default(); 2];
    targets = [TargetInput::default(); 2];
    targets[0].enable = 0x1;
    targets[1].enable = 0x1;
    targets[0].base = 0x100;
    targets[1].base = 0x200;
    targets[0].mask = 0xffffff00;
    targets[1].mask = 0xffffff00;
    initiators[0].a_valid = 0x1;
    initiators[0].a_opcode = 0x4;
    initiators[0].a_size = 0x2;
    initiators[0].a_mask = 0xf;
    initiators[0].a_address = 0x304;
    initiators[0].d_ready = 0x1;
    targets[0].a_ready = 0x1;
    targets[1].a_ready = 0x1;
    targets[1].d_valid = 0x1;
    targets[1].d_opcode = 0x1;
    targets[1].d_size = 0x2;
    targets[1].d_data = 0x1234;
    assert!(model
        .evaluate(
            false,
            &initiators[..],
            &targets[..],
            &mut preview_master[..],
            &mut preview_target[..],
        )
        .is_ok());
    assert!(model.tick(false, &initiators[..], &targets[..], &mut master[..], &mut target[..]).is_ok());
    assert_eq!(master, preview_master);
    assert_eq!(target, preview_target);
    assert_eq!(master[0].a_ready, 0x1);
    assert!(model
        .evaluate(
            false,
            &initiators[..],
            &targets[..],
            &mut preview_master[..],
            &mut preview_target[..],
        )
        .is_ok());
    assert!(model.tick(false, &initiators[..], &targets[..], &mut master[..], &mut target[..]).is_ok());
    assert_eq!(master, preview_master);
    assert_eq!(target, preview_target);
    assert_eq!(master[0].d_valid, 0x1);
    assert_eq!(master[0].d_opcode, 0x1);
    assert_eq!(master[0].d_size, 0x2);
    assert_eq!(master[0].d_denied, 0x1);
    assert_eq!(master[0].d_corrupt, 0x1);
    assert!(model
        .evaluate(
            false,
            &initiators[..],
            &targets[..],
            &mut preview_master[..],
            &mut preview_target[..],
        )
        .is_ok());
    assert!(model.tick(false, &initiators[..], &targets[..], &mut master[..], &mut target[..]).is_ok());
    assert_eq!(master, preview_master);
    assert_eq!(target, preview_target);
    assert_eq!(master[0].a_ready, 0x1);
    assert!(model
        .evaluate(
            false,
            &initiators[..],
            &targets[..],
            &mut preview_master[..],
            &mut preview_target[..],
        )
        .is_ok());
    assert!(model.tick(false, &initiators[..], &targets[..], &mut master[..], &mut target[..]).is_ok());
    assert_eq!(master, preview_master);
    assert_eq!(target, preview_target);
    assert_eq!(master[0].d_valid, 0x1);
    assert_eq!(master[0].d_opcode, 0x1);
    assert_eq!(master[0].d_size, 0x2);
    assert_eq!(master[0].d_denied, 0x1);
    assert_eq!(master[0].d_corrupt, 0x1);
    assert!(model
        .evaluate(
            false,
            &initiators[..],
            &targets[..],
            &mut preview_master[..],
            &mut preview_target[..],
        )
        .is_ok());
    assert!(model.tick(false, &initiators[..], &targets[..], &mut master[..], &mut target[..]).is_ok());
    assert_eq!(master, preview_master);
    assert_eq!(target, preview_target);
    assert_eq!(master[0].a_ready, 0x1);
    println!("MSI / TL passed");
}
