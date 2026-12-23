--
  --  File Name:         MessagePkg.vhd
  --  Design Unit Name:  MessagePkg
  --  Revision:          STANDARD VERSION,  revision 2015.01
  --
  --  Maintainer:        Jim Lewis      email:  jim@synthworks.com
  --  Contributor(s):
  --     Jim Lewis          SynthWorks
  --
  --
  --  Package Defines
  --      Data structure for multi-line name/message to be associated with a data structure.
  --
  --  Developed for:
  --        SynthWorks Design Inc.
  --        VHDL Training Classes
  --        11898 SW 128th Ave.  Tigard, Or  97223
  --        http://www.SynthWorks.com
  --
  --  Revision History:
  --    Date      Version    Description
  --    06/2010   0.1        Initial revision
  --    07/2014   2014.07    Moved specialization required by CoveragePkg to CoveragePkg
  --    07/2014   2014.07a   Removed initialized pointers which can lead to memory leaks.
  --    01/2015   2015.01    Removed initialized parameter from Get
  --    04/2018   2018.04    Minor updates to alert message
  --    01/2020   2020.01    Updated Licenses to Apache
  --
  --
  --  This file is part of OSVVM.
  --
  --  Copyright (c) 2010 - 2020 by SynthWorks Design Inc.
  --
  --  Licensed under the Apache License, Version 2.0 (the "License");
  --  you may not use this file except in compliance with the License.
  --  You may obtain a copy of the License at
  --
  --      https://www.apache.org/licenses/LICENSE-2.0
  --
  --  Unless required by applicable law or agreed to in writing, software
  --  distributed under the License is distributed on an "AS IS" BASIS,
  --  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
  --  See the License for the specific language governing permissions and
  --  limitations under the License.
  --
  use work.OsvvmGlobalPkg.all;
  use work.AlertLogPkg.all;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use ieee.math_real.all;
  use std.textio.all;

-- Provide protected access to message storage.
package MessagePkg is

  type MessagePType is protected

    procedure Set (MessageIn : String);

    impure function Get (ItemNumber : integer) return string;

    impure function GetCount return integer;

    impure function IsSet return boolean;

    procedure Clear; -- clear message

    procedure Deallocate; -- clear message

  end protected MessagePType;

end package MessagePkg;

--- ///////////////////////////////////////////////////////////////////////////
--- ///////////////////////////////////////////////////////////////////////////
--- ///////////////////////////////////////////////////////////////////////////

-- Serialize updates and release message storage on deallocation.

package body MessagePkg is

  -- Local Data Structure Types

  type LineArrayType is array (natural range <>) of line;

  type LineArrayPtrType is access LineArrayType;

  type MessagePType is protected body

    variable message_count      : integer := 0;
    constant INITIAL_ITEM_COUNT : integer := 16;

    variable max_message_count : integer := 0;
    variable message_ptr       : LineArrayPtrType;

    ------------------------------------------------------------

    procedure Set (MessageIn : String) is

      ------------------------------------------------------------
      variable name_ptr : line;
      variable old_max_message_count : integer;
      variable old_message_ptr : LineArrayPtrType;

    begin

      message_count := message_count + 1;

      if message_count > max_message_count then
        old_max_message_count := max_message_count;
        max_message_count     := max_message_count + INITIAL_ITEM_COUNT;
        old_message_ptr       := message_ptr;
        message_ptr           := new LineArrayType(1 to max_message_count);

        for i in 1 to old_max_message_count loop

          message_ptr(i) := old_message_ptr(i);

        end loop;

        Deallocate(old_message_ptr);
      end if;

      message_ptr(message_count) := new string'(MessageIn);

    end procedure Set;

    ------------------------------------------------------------

    impure function Get (ItemNumber : integer) return string is

    ------------------------------------------------------------

    begin

      if message_count > 0 then
        if ItemNumber >= 1 and ItemNumber <= message_count then
          return message_ptr(ItemNumber).all;
        else
          Alert(OSVVM_ALERTLOG_ID, "OSVVM.MessagePkg.Get input value out of range", FAILURE);
          return ""; -- error if this happens
        end if;
      else
        Alert(OSVVM_ALERTLOG_ID, "OSVVM.MessagePkg.Get message is not set", FAILURE);
        return ""; -- error if this happens
      end if;

    end function Get;

    ------------------------------------------------------------

    impure function GetCount return integer is

    ------------------------------------------------------------

    begin

      return message_count;

    end function GetCount;

    ------------------------------------------------------------

    impure function IsSet return boolean is

    ------------------------------------------------------------

    begin

      return message_count > 0;

    end function IsSet;

    ------------------------------------------------------------

    procedure Deallocate is  -- clear message

      ------------------------------------------------------------
      variable cur_ptr : LineArrayPtrType;

    begin

      for i in 1 to message_count loop

        deallocate(message_ptr(i));

      end loop;

      message_count     := 0;
      max_message_count := 0;
      deallocate(message_ptr);

    end procedure Deallocate;

    ------------------------------------------------------------

    procedure Clear is  -- clear

    ------------------------------------------------------------

    begin

      Deallocate;

    end procedure Clear;

  end protected body MessagePType;

end package body MessagePkg;
