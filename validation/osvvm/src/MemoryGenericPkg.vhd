--
  --  File Name:         MemoryGenericPkg.vhd
  --  Design Unit Name:  MemoryGenericPkg
  --  Revision:          STANDARD VERSION
  --
  --  Maintainer:        Jim Lewis      email:  jim@synthworks.com
  --  Contributor(s):
  --     Jim Lewis      email:  jim@synthworks.com
  --
  --  Description
  --      Package defines a protected type, MemoryPType, and methods
  --      for efficiently implementing memory data structures
  --
  --  Developed for:
  --        SynthWorks Design Inc.
  --        VHDL Training Classes
  --        11898 SW 128th Ave.  Tigard, Or  97223
  --        http://www.SynthWorks.com
  --
  --  Revision History:
  --    Date      Version    Description
  --    01/2023   2023.01    Updated address checks in MemRead and MemWrite
  --    11/2022   2022.11    Updated default search to PRIVATE_NAME
  --    08/2022   2022.08    Refactored and added generics for base type
  --    02/2022   2022.02    Updated NewID with ReportMode, Search, PrintParent.   Supports searching for Memory models.
  --    06/2021   2021.06    Updated Data Structure, IDs for new use model, and Wrapper Subprograms
  --    01/2020   2020.01    Updated Licenses to Apache
  --    11/2016   2016.11    Refinement to MemRead to return value, X (if X), U (if not initialized)
  --    01/2016   2016.01    Update for buf.all(buf'left)
  --    06/2015   2015.06    Updated for Alerts, ...
  --    ...       ...        Numerous revisions for VHDL Testbenches and Verification
  --    05/2005   0.1        Initial revision
  --
  --
  --  This file is part of OSVVM.
  --
  --  Copyright (c) 2005 - 2022 by SynthWorks Design Inc.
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
  use std.textio.all;

library IEEE;
  use IEEE.std_logic_1164.all;
  use IEEE.numeric_std.all;
  use IEEE.numeric_std_unsigned.all;
  use IEEE.math_real.all;
  use work.TextUtilPkg.all;
  use work.TranscriptPkg.all;
  use work.AlertLogPkg.all;
  use work.NameStorePkg.all;
  use work.ResolutionPkg.all;

  -- Temporary workaround for MemoryBaseType
  use work.MemorySupportPkg.MemoryBaseType;

-- Parameterize the memory model by its data encoding and storage size.
package MemoryGenericPkg is

  generic (
    --    type MemoryBaseType ;
    function SizeMemoryBaseType(Size : integer) return integer;       -- is <> ;
    function ToMemoryBaseType  (
A : std_logic_vector;
Size : integer
) return MemoryBaseType;                                              -- is <> ;
    function FromMemoryBaseType(
A : MemoryBaseType;
Size : integer
) return std_logic_vector;                                            -- is <> ;
    function InitMemoryBaseType(Size : integer) return MemoryBaseType -- is <>
  );

  type MemoryIDType is record
    ID : integer_max;
  end record MemoryIDType;

  type MemoryIDArrayType is array (integer range <>) of MemoryIDType;

  constant OSVVM_MEMORY_ALERTLOG_ID : AlertLogIDType := OSVVM_ALERTLOG_ID;

  ------------------------------------------------------------

  impure function NewID (
    Name                : String;
    AddrWidth           : integer;
    DataWidth           : integer;
    ParentID            : AlertLogIDType          := OSVVM_MEMORY_ALERTLOG_ID;
    ReportMode          : AlertLogReportModeType  := ENABLED;
    Search              : NameSearchType          := PRIVATE_NAME;
    PrintParent         : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
  ) return MemoryIDType;

  ------------------------------------------------------------

  procedure MemWrite (
    ID   : MemoryIDType;
    Addr : std_logic_vector;
    Data : std_logic_vector
  );

  procedure MemRead (
    ID   : in MemoryIDType;
    Addr : in  std_logic_vector;
    Data : out std_logic_vector
  );

  impure function MemRead (
    ID    : MemoryIDType;
    Addr  : std_logic_vector
  ) return std_logic_vector;

  ------------------------------------------------------------

  procedure MemErase (ID : in MemoryIDType);

  ------------------------------------------------------------

  impure function GetAlertLogID (ID : in MemoryIDType) return AlertLogIDType;

  ------------------------------------------------------------

  procedure FileReadH ( -- Hexadecimal File Read
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector;
    EndAddr   : std_logic_vector
  );

  procedure FileReadH (
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector
  );

  procedure FileReadH (
    ID       : MemoryIDType;
    FileName : string
  );

  ------------------------------------------------------------

  procedure FileReadB ( -- Binary File Read
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector;
    EndAddr   : std_logic_vector
  );

  procedure FileReadB (
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector
  );

  procedure FileReadB (
    ID       : MemoryIDType;
    FileName : string
  );

  ------------------------------------------------------------

  procedure FileWriteH ( -- Hexadecimal File Write
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector;
    EndAddr   : std_logic_vector
  );

  procedure FileWriteH (
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector
  );

  procedure FileWriteH (
    ID       : MemoryIDType;
    FileName : string
  );

  ------------------------------------------------------------

  procedure FileWriteB ( -- Binary File Write
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector;
    EndAddr   : std_logic_vector
  );

  procedure FileWriteB (
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector
  );

  procedure FileWriteB (
    ID       : MemoryIDType;
    FileName : string
  );

  type MemoryPType is protected

    ------------------------------------------------------------

    impure function NewID (
      Name                : String;
      AddrWidth           : integer;
      DataWidth           : integer;
      ParentID            : AlertLogIDType          := OSVVM_MEMORY_ALERTLOG_ID;
      ReportMode          : AlertLogReportModeType  := ENABLED;
      Search              : NameSearchType          := PRIVATE_NAME;
      PrintParent         : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
    ) return integer;

    ------------------------------------------------------------

    procedure MemWrite (
      ID   : integer;
      Addr : std_logic_vector;
      Data : std_logic_vector
    );

    procedure MemRead (
      ID   : in integer;
      Addr : in  std_logic_vector;
      Data : out std_logic_vector
    );

    impure function MemRead (
      ID    : integer;
      Addr  : std_logic_vector
    ) return std_logic_vector;

    ------------------------------------------------------------

    procedure MemErase (ID : integer);

    impure function GetAlertLogID (ID : integer) return AlertLogIDType;

    ------------------------------------------------------------

    procedure FileReadH ( -- Hexadecimal File Read
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    );

    procedure FileReadH (
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector
    );

    procedure FileReadH (
      ID       : integer;
      FileName : string
    );

    ------------------------------------------------------------

    procedure FileReadB ( -- Binary File Read
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    );

    procedure FileReadB (
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector
    );

    procedure FileReadB (
      ID       : integer;
      FileName : string
    );

    ------------------------------------------------------------

    procedure FileWriteH ( -- Hexadecimal File Write
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    );

    procedure FileWriteH (
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector
    );

    procedure FileWriteH (
      ID       : integer;
      FileName : string
    );

    ------------------------------------------------------------

    procedure FileWriteB ( -- Binary File Write
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    );

    procedure FileWriteB (
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector
    );

    procedure FileWriteB (
      ID       : integer;
      FileName : string
    );

    ------------------------------------------------------------
    -- Destroys the entire data structure
    -- Usage:  At the end of the simulation to remove all
    -- memory used by data structure.
    -- Note, a normal simulator does this for you.
    -- You only need this if the simulator is broken.

    procedure deallocate;

    ------------------------------------------------------------
    -- /////////////////////////////////////////
    -- Historical Interface
    --   In the new implementation, these use index 1.
    --   These are for backward compatibility support
    --
    -- /////////////////////////////////////////
    ------------------------------------------------------------

    procedure MemInit (
      AddrWidth : in  integer;
      DataWidth : in  integer
    );

    ------------------------------------------------------------

    procedure MemWrite (
      Addr : in  std_logic_vector;
      Data : in  std_logic_vector
    );

    ------------------------------------------------------------

    procedure MemRead (
      Addr : in  std_logic_vector;
      Data : out std_logic_vector
    );

    impure function MemRead (Addr  : std_logic_vector) return std_logic_vector;

    ------------------------------------------------------------

    procedure MemErase;

    ------------------------------------------------------------

    procedure SetAlertLogID (A : AlertLogIDType);

    procedure SetAlertLogID (
      Name            : string;
      ParentID        : AlertLogIDType := OSVVM_MEMORY_ALERTLOG_ID;
      CreateHierarchy : Boolean        := TRUE
    );

    impure function GetAlertLogID return AlertLogIDType;

    ------------------------------------------------------------

    procedure FileReadH ( -- Hexadecimal File Read
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    );

    procedure FileReadH (
      FileName  : string;
      StartAddr : std_logic_vector
    );

    procedure FileReadH (FileName : string);

    ------------------------------------------------------------

    procedure FileReadB ( -- Binary File Read
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    );

    procedure FileReadB (
      FileName  : string;
      StartAddr : std_logic_vector
    );

    procedure FileReadB (FileName : string);

    ------------------------------------------------------------

    procedure FileWriteH ( -- Hexadecimal File Write
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    );

    procedure FileWriteH (
      FileName  : string;
      StartAddr : std_logic_vector
    );

    procedure FileWriteH (FileName : string);

    ------------------------------------------------------------

    procedure FileWriteB ( -- Binary File Write
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    );

    procedure FileWriteB (
      FileName  : string;
      StartAddr : std_logic_vector
    );

    procedure FileWriteB (FileName : string);

  end protected MemoryPType;

end MemoryGenericPkg;

-- Store memory blocks and convert words through the configured encoding functions.

package body MemoryGenericPkg is

  constant BLOCK_WIDTH : integer := 10;

  type MemoryPType is protected body

    type MemBlockType is array (integer range <>) of MemoryBaseType;

    type MemBlockPtrType is access MemBlockType;

    type MemArrayType is array (integer range <>) of MemBlockPtrType;

    type MemArrayPtrType is access MemArrayType;

    type FileFormatType is (BINARY, HEX);

    type MemStructType is record
      MemArrayPtr         : MemArrayPtrType;
      AddrWidth           : integer;
      DataWidth           : natural;
      BlockWidth          : natural;
      MemoryBaseTypeWidth : natural;
      AlertLogID          : AlertLogIDType;
    end record MemStructType;

    -- New Structure

    type ItemArrayType is array (integer range <>) of MemStructType;

    type ItemArrayPtrType is access ItemArrayType;

    variable template            : ItemArrayType(1 to 1) := (1 => (NULL, -1, 1, 0, 0, OSVVM_MEMORY_ALERTLOG_ID));  -- Work around for QS 2020.04 and 2021.02
    constant MEM_STRUCT_PTR_LEFT : integer               := template'left;

    variable mem_struct_ptr : ItemArrayPtrType := new ItemArrayType'(template);
    variable num_items      : integer          := 0;
    --    constant MIN_NUM_ITEMS    : integer := 4 ; -- Temporarily small for testing
    constant MIN_NUM_ITEMS : integer := 32; -- Min amount to resize array

    variable local_name_store : NameStorePType;

    ------------------------------------------------------------
    -- Package Local

    function NormalizeArraySize (
      NewNumItems : integer;
      MinNumItems : integer
    ) return integer is

      ------------------------------------------------------------
      variable norm_num_items : integer := NewNumItems;
      variable mod_num_items  : integer := 0;

    begin

      mod_num_items := NewNumItems mod MinNumItems;

      if mod_num_items > 0 then
        norm_num_items := norm_num_items + (MinNumItems - mod_num_items);
      end if;

      return norm_num_items;

    end function NormalizeArraySize;

    ------------------------------------------------------------
    -- Package Local

    procedure GrowNumberItems (
      ------------------------------------------------------------
      variable ItemArrayPtr : inout ItemArrayPtrType;
      variable NumItems     : inout integer;
      constant GrowAmount   : in integer;
      --      constant NewNumItems      : in integer ;
      --      constant CurNumItems      : in integer ;
      constant MinNumItems : in integer
    ) is

      variable old_item_array_ptr  : ItemArrayPtrType;
      variable new_num_items : integer;

    begin

      new_num_items := NumItems + GrowAmount;
      -- Array Allocated in declaration to have a single item, but no items (historical mode)
      -- if ItemArrayPtr = NULL then
      --  ItemArrayPtr := new ItemArrayType(1 to NormalizeArraySize(NewNumItems, MinNumItems)) ;
      -- elsif NewNumItems > ItemArrayPtr'length then
      if new_num_items > ItemArrayPtr'length then
        old_item_array_ptr              := ItemArrayPtr;
        ItemArrayPtr                    := new ItemArrayType(1 to NormalizeArraySize(new_num_items, MinNumItems));
        ItemArrayPtr.all(1 to NumItems) := old_item_array_ptr.all(1 to NumItems);
        deallocate(old_item_array_ptr);
      end if;

      NumItems := new_num_items;

    end procedure GrowNumberItems;

    ------------------------------------------------------------
    -- PT Local

    procedure MemInit (
      ID        : integer;
      AddrWidth : integer;
      DataWidth : integer
    ) is

      ------------------------------------------------------------
      constant ADJ_BLOCK_WIDTH : integer := minimum(BLOCK_WIDTH, AddrWidth);

    begin

      if AddrWidth <= 0 then
        Alert(mem_struct_ptr(ID).AlertLogID, "MemoryPkg.MemInit/NewID.  AddrWidth = " & to_string(AddrWidth) & " must be > 0.", FAILURE);
        return;
      end if;

      --      if DataWidth <= 0 or DataWidth > 31 then
      --        Alert(MemStructPtr(ID).AlertLogID, "MemoryPkg.MemInit/NewID.  DataWidth = " & to_string(DataWidth) & " must be > 0 and <= 31.", FAILURE) ;
      if DataWidth <= 0 then
        Alert(mem_struct_ptr(ID).AlertLogID, "MemoryPkg.MemInit/NewID.  DataWidth = " & to_string(DataWidth) & " must be > 0 ", FAILURE);
        return;
      end if;

      mem_struct_ptr(ID).AddrWidth           := AddrWidth;
      mem_struct_ptr(ID).DataWidth           := DataWidth;
      mem_struct_ptr(ID).MemoryBaseTypeWidth := SizeMemoryBaseType(DataWidth);
      mem_struct_ptr(ID).BlockWidth          := ADJ_BLOCK_WIDTH;
      mem_struct_ptr(ID).MemArrayPtr         := new MemArrayType(0 to 2 ** (AddrWidth - ADJ_BLOCK_WIDTH) - 1);

    end procedure MemInit;

    ------------------------------------------------------------

    impure function NewID (
      ------------------------------------------------------------
      Name                : String;
      AddrWidth           : integer;
      DataWidth           : integer;
      ParentID            : AlertLogIDType          := OSVVM_MEMORY_ALERTLOG_ID;
      ReportMode          : AlertLogReportModeType  := ENABLED;
      Search              : NameSearchType          := PRIVATE_NAME;
      PrintParent         : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
    ) return integer is

      variable name_id              : integer;
      variable resolved_search      : NameSearchType;
      variable resolved_print_parent : AlertLogPrintParentType;

    begin

      resolved_search       := ResolveSearch     (ParentID /= OSVVM_MEMORY_ALERTLOG_ID, Search);
      resolved_print_parent := ResolvePrintParent(ParentID /= OSVVM_MEMORY_ALERTLOG_ID, PrintParent);

      name_id := local_name_store.find(Name, ParentID, resolved_search);

      -- Share the memory if they match
      if name_id /= ID_NOT_FOUND.ID then
        if mem_struct_ptr(num_items).MemArrayPtr /= NULL then
          -- Found ID and structure exists, does structure match?
          AlertIf(mem_struct_ptr(num_items).AlertLogID, AddrWidth /= mem_struct_ptr(name_id).AddrWidth,
                  "NewID: AddrWidth: " & to_string(AddrWidth) & " /= Existing AddrWidth: "  & to_string(mem_struct_ptr(name_id).AddrWidth), FAILURE);
          AlertIf(mem_struct_ptr(num_items).AlertLogID, DataWidth /= mem_struct_ptr(name_id).DataWidth,
                  "NewID: DataWidth: " & to_string(DataWidth) & " /= Existing DataWidth: "  & to_string(mem_struct_ptr(name_id).DataWidth), FAILURE);
        -- NameStore IDs are issued sequentially and match MemoryID
        else
          -- Found ID and structure does not exist, Reconstruct Memory
          MemInit(name_id, AddrWidth, DataWidth);
        end if;
        return name_id;
      else
        -- Add New Memory to Structure
        GrowNumberItems(mem_struct_ptr, num_items, GrowAmount => 1, MinNumItems => MIN_NUM_ITEMS);
        -- Create AlertLogID
        mem_struct_ptr(num_items).AlertLogID := NewID(Name, ParentID, ReportMode, resolved_print_parent, CreateHierarchy => FALSE);
        -- Construct Memory, Reports agains AlertLogID
        MemInit(num_items, AddrWidth, DataWidth);
        -- Add item to NameStore
        name_id := local_name_store.NewID(Name, ParentID, resolved_search);
        -- Check NameStore Index vs MemoryIndex
        AlertIfNotEqual(mem_struct_ptr(num_items).AlertLogID, name_id, num_items, "MemoryStore, Check Index of LocalNameStore matches MemoryID");
        return num_items;
      end if;

    end function NewID;

    ------------------------------------------------------------
    -- PT Local

    impure function IdOutOfRange (
      ------------------------------------------------------------
      constant ID    : in integer;
      constant Name  : in string
    ) return boolean is
    begin

      return AlertIf(OSVVM_MEMORY_ALERTLOG_ID, ID < mem_struct_ptr'low or ID > mem_struct_ptr'high,
         "MemoryPkg." & Name & " ID: " & to_string(ID) &
               "is not in the range (" & to_string(mem_struct_ptr'low) &
               " to " & to_string(mem_struct_ptr'high) & ")",
         FAILURE);

    end function IdOutOfRange;

    ------------------------------------------------------------
    -- Local
    -- This is a temporary solution that works around GHDL issues

    function InitMemoryBlockType (
      BlockWidth : integer;
      BaseWidth : integer
    ) return MemBlockType is

      ------------------------------------------------------------
      -- This keeps MemoryBaseType from being a generic type
      constant BASE_U : MemoryBaseType(BaseWidth - 1 downto 0) := InitMemoryBaseType(BaseWidth);

    --!! GHDL Bug     constant BaseU : MemoryBaseType := InitMemoryBaseType(BaseWidth) ;

    begin

      return MemBlockType'(0 to 2 ** BlockWidth - 1 => BASE_U);

    end function InitMemoryBlockType;

    ------------------------------------------------------------

    procedure MemWrite (
      ------------------------------------------------------------
      ID   : integer;
      Addr : std_logic_vector;
      Data : std_logic_vector
    ) is

      variable BlockWidth : integer;
      variable AddrWidth : integer;
      variable memory_base_width : integer;
      --      constant BlockWidth : integer := MemStructPtr(ID).BlockWidth;
      variable block_addr  : integer;
      variable word_addr  : integer;
      alias aAddr : std_logic_vector(Addr'length - 1 downto 0) is Addr;
    --      subtype MemBlockSubType is MemBlockType(0 to 2**BlockWidth-1) ;

    begin

      if IdOutOfRange(ID, "MemWrite") then
        return;
      end if;

      AddrWidth := mem_struct_ptr(ID).AddrWidth;

      -- Check Bounds of Address and if memory is initialized
      if Addr'length > AddrWidth then
        if (mem_struct_ptr(ID).MemArrayPtr = NULL) then
          Alert(mem_struct_ptr(ID).AlertLogID, "MemoryPkg.MemWrite:  Memory not initialized, Write Ignored.", FAILURE);
          return;
        elsif aAddr(aAddr'left downto AddrWidth) /= 0 then
          Alert(mem_struct_ptr(ID).AlertLogID, "MemoryPkg.MemWrite:  Address value " & to_hxstring(Addr) & " goes beyond memory address width: " & to_string(mem_struct_ptr(ID).AddrWidth), FAILURE);
          return;
        end if;
      end if;

      -- Check Bounds on Data
      if Data'length /= mem_struct_ptr(ID).DataWidth then
        Alert(mem_struct_ptr(ID).AlertLogID, "MemoryPkg.MemWrite:  Data'length: " & to_string(Data'length) & " /= Memory Data Width: " & to_string(mem_struct_ptr(ID).DataWidth), FAILURE);
        return;
      end if;

      if is_X(Addr) then
        Alert(mem_struct_ptr(ID).AlertLogID, "MemoryPkg.MemWrite:  Address X, Write Ignored.");
        return;
      end if;

      BlockWidth := mem_struct_ptr(ID).BlockWidth;

      -- Slice out upper address to form block address
      if aAddr'high >= BlockWidth then
        block_addr := to_integer(aAddr(aAddr'high downto BlockWidth));
      else
        block_addr := 0;
      end if;

      memory_base_width := mem_struct_ptr(ID).MemoryBaseTypeWidth;

      -- If empty, allocate a memory block
      if (mem_struct_ptr(ID).MemArrayPtr(block_addr) = NULL) then
        mem_struct_ptr(ID).MemArrayPtr(block_addr) := new
            MemBlockType'(InitMemoryBlockType(BlockWidth, memory_base_width));

      -- Long term, we need the first one to allow transition of MemoryBaseType to a generic.
      --!! GHDL Bug        MemStructPtr(ID).MemArrayPtr(BlockAddr) := new
      --!! GHDL Bug            MemBlockType'(0 to 2**BlockWidth-1 =>  InitMemoryBaseType(MemoryBaseWidth) ) ;
      --        MemStructPtr(ID).MemArrayPtr(BlockAddr) := new
      --          MemBlockType(0 to 2**BlockWidth-1)(MemoryBaseWidth-1 downto 0) ;
      --!! GHDL Bug        MemStructPtr(ID).MemArrayPtr(BlockAddr).all := (0 to 2**BlockWidth-1 => InitMemoryBaseType(MemoryBaseWidth));
      end if;

      -- Address of a word within a block
      word_addr := to_integer(aAddr(BlockWidth - 1 downto 0));

      -- Write to BlockAddr, WordAddr
      mem_struct_ptr(ID).MemArrayPtr(block_addr)(word_addr) := ToMemoryBaseType(Data, memory_base_width);

    end procedure MemWrite;

    ------------------------------------------------------------

    procedure MemRead (
      ------------------------------------------------------------
      ID   : in integer;
      Addr : in  std_logic_vector;
      Data : out std_logic_vector
    ) is

      variable BlockWidth : integer;
      variable AddrWidth : integer;
      variable block_addr  : integer;
      variable word_addr  : integer;
      alias aAddr : std_logic_vector(Addr'length - 1 downto 0) is Addr;

    begin

      if IdOutOfRange(ID, "MemRead") then
        return;
      end if;

      AddrWidth := mem_struct_ptr(ID).AddrWidth;

      -- Check Bounds of Address and if memory is initialized
      if Addr'length > AddrWidth then
        Data := (Data'range => 'U');
        if (mem_struct_ptr(ID).MemArrayPtr = NULL) then
          Alert(mem_struct_ptr(ID).AlertLogID, "MemoryPkg.MemRead:  Memory not initialized. Returning U", FAILURE);
          return;
        elsif aAddr(aAddr'left downto AddrWidth) /= 0 then
          Alert(mem_struct_ptr(ID).AlertLogID, "MemoryPkg.MemRead:  Address value " & to_hxstring(Addr) & " goes beyond memory address width: " & to_string(mem_struct_ptr(ID).AddrWidth), FAILURE);
          return;
        end if;
      end if;

      -- Check Bounds on Data
      if Data'length /= mem_struct_ptr(ID).DataWidth then
        Alert(mem_struct_ptr(ID).AlertLogID, "MemoryPkg.MemRead:  Data'length: " & to_string(Data'length) & " /= Memory Data Width: " & to_string(mem_struct_ptr(ID).DataWidth), FAILURE);
        Data := (Data'range => 'U');
        return;
      end if;

      -- If Addr X, data = X
      if is_X(aAddr) then
        Data := (Data'range => 'X');
        return;
      end if;

      BlockWidth := mem_struct_ptr(ID).BlockWidth;

      -- Slice out upper address to form block address
      if aAddr'high >= BlockWidth then
        block_addr := to_integer(aAddr(aAddr'high downto BlockWidth));
      else
        block_addr := 0;
      end if;

      -- Empty Block, return all U
      if (mem_struct_ptr(ID).MemArrayPtr(block_addr) = NULL) then
        Data := (Data'range => 'U');
        return;
      end if;

      -- Address of a word within a block
      word_addr := to_integer(aAddr(BlockWidth - 1 downto 0));

      Data := FromMemoryBaseType(mem_struct_ptr(ID).MemArrayPtr(block_addr)(word_addr), Data'length);

    end procedure MemRead;

    ------------------------------------------------------------

    impure function MemRead (
      ID    : integer;
      Addr  : std_logic_vector
    ) return std_logic_vector is

      ------------------------------------------------------------
      constant ID_CHECK_OK : boolean := IdOutOfRange(ID, "MemRead function");
      constant DATA_WIDTH : integer  := mem_struct_ptr(ID).DataWidth;

      variable data  : std_logic_vector(DATA_WIDTH - 1 downto 0);

    begin

      MemRead(ID, Addr, data);
      return data;

    end function MemRead;

    ------------------------------------------------------------

    procedure MemErase (ID : integer) is

    -- Erase the memory, but not the array of pointers
    ------------------------------------------------------------

    begin

      if IdOutOfRange(ID, "MemErase") then
        return;
      end if;

      for block_addr in mem_struct_ptr(ID).MemArrayPtr'range loop

        if (mem_struct_ptr(ID).MemArrayPtr(block_addr) /= NULL) then
          deallocate (mem_struct_ptr(ID).MemArrayPtr(block_addr));
        end if;

      end loop;

    end procedure;

    ------------------------------------------------------------

    impure function GetAlertLogID (ID : integer) return AlertLogIDType is

    ------------------------------------------------------------

    begin

      if IdOutOfRange(ID, "MemErase") then
        return ALERTLOG_ID_NOT_FOUND;
      else
        return mem_struct_ptr(ID).AlertLogID;
      end if;

    end function GetAlertLogID;

    ------------------------------------------------------------
    -- PT Local

    procedure FileReadX (
      -- Hexadecimal or Binary File Read
      ------------------------------------------------------------
      ID         : integer;
      FileName   : string;
      DataFormat : FileFormatType;
      StartAddr  : std_logic_vector;
      EndAddr    : std_logic_vector
    ) is

      constant ADDR_WIDTH : integer := mem_struct_ptr(ID).AddrWidth;
      constant DATA_WIDTH : integer := mem_struct_ptr(ID).DataWidth;

      --      constant TemplateRange : std_logic_vector := (ADDR_WIDTH-1 downto 0 => '0') ;
      -- Format:
      --  @hh..h     -- Address in hex
      --  hhh_XX_ZZ  -- data values in hex - space delimited
      --  "--" or "//" -- comments
      file MemFile : text open read_mode is FileName;

      variable addr             : std_logic_vector(ADDR_WIDTH - 1 downto 0);
      variable small_addr        : std_logic_vector(ADDR_WIDTH - 1 downto 0);
      variable big_addr          : std_logic_vector(ADDR_WIDTH - 1 downto 0);
      variable data             : std_logic_vector(DATA_WIDTH - 1 downto 0);
      variable line_num          : natural;
      variable item_num          : natural;
      variable addr_inc          : std_logic_vector(ADDR_WIDTH - 1 downto 0);
      variable buf              : line;
      variable read_valid        : boolean;
      variable empty            : boolean;
      variable multi_line_comment : boolean;
      variable next_char         : character;
      variable str_len           : integer;

    begin

      multi_line_comment := FALSE;

      if StartAddr'length /= ADDR_WIDTH and EndAddr'length /= ADDR_WIDTH then
        if (mem_struct_ptr(ID).MemArrayPtr = NULL) then
          Alert(mem_struct_ptr(ID).AlertLogID, "MemoryPkg.FileReadX:  Memory not initialized, FileRead Ignored.", FAILURE);
        else
          Alert(mem_struct_ptr(ID).AlertLogID, "MemoryPkg.FileReadX:  Addr'length: " & to_string(addr'length) & " /= Memory Address Width: " & to_string(ADDR_WIDTH), FAILURE);
        end if;
        return;
      end if;

      addr     := StartAddr;
      line_num := 0;

      if StartAddr <= EndAddr then
        small_addr := StartAddr;
        big_addr   := EndAddr;
        addr_inc   := (ADDR_WIDTH - 1 downto 0 => '0') + 1;
      else
        small_addr := EndAddr;
        big_addr   := StartAddr;
        addr_inc   := (others => '1');  -- -1
      end if;

      ReadLineLoop : while not EndFile(MemFile) loop

        ReadLine(MemFile, buf);
        line_num := line_num + 1;
        item_num := 0;

        ItemLoop : loop

          EmptyOrCommentLine(buf, empty, multi_line_comment);
          exit ItemLoop when empty;
          item_num  := item_num + 1;
          next_char := buf.all(buf'left);

          if (next_char = '@') then
            -- Get Address
            read(buf, next_char);
            ReadHexToken(buf, addr, str_len);
            exit ReadLineLoop when AlertIf(mem_struct_ptr(ID).AlertLogID, str_len = 0, "MemoryPkg.FileReadX: Address length 0 on line: " & to_string(line_num), FAILURE);
            exit ItemLoop when AlertIf(mem_struct_ptr(ID).AlertLogID, addr < small_addr,
                                           "MemoryPkg.FileReadX: Address in file: " & to_hxstring(addr) &
                                           " < StartAddr: " & to_hxstring(StartAddr) & " on line: " & to_string(line_num));
            exit ItemLoop when AlertIf(mem_struct_ptr(ID).AlertLogID, addr > big_addr,
                                           "MemoryPkg.FileReadX: Address in file: " & to_hxstring(addr) &
                                           " > EndAddr: " & to_hxstring(big_addr) & " on line: " & to_string(line_num));
          elsif DataFormat = HEX and IsHexOrStdLogic(next_char) then
            -- Get Hex Data
            ReadHexToken(buf, data, str_len);
            exit ReadLineLoop when AlertIfNot(mem_struct_ptr(ID).AlertLogID, str_len > 0,
              "MemoryPkg.FileReadH: Error while reading data on line: " & to_string(line_num) &
              "  Item number: " & to_string(item_num), FAILURE);
            log(mem_struct_ptr(ID).AlertLogID, "MemoryPkg.FileReadX:  MemWrite(Addr => " & to_hxstring(addr) & ", Data => " & to_hxstring(data) & ")", DEBUG);
            MemWrite(ID, addr, data);
            addr := addr + addr_inc;
          elsif DataFormat = BINARY and isstd_logic(next_char) then
            -- Get Binary Data
            -- read(buf, data, ReadValid) ;
            ReadBinaryToken(buf, data, str_len);
            -- exit ReadLineLoop when AlertIfNot(MemStructPtr(ID).AlertLogID, ReadValid,
            exit ReadLineLoop when AlertIfNot(mem_struct_ptr(ID).AlertLogID, str_len > 0,
              "MemoryPkg.FileReadB: Error while reading data on line: " & to_string(line_num) &
              "  Item number: " & to_string(item_num), FAILURE);
            log(mem_struct_ptr(ID).AlertLogID, "MemoryPkg.FileReadX:  MemWrite(Addr => " & to_hxstring(addr) & ", Data => " & to_string(data) & ")", DEBUG);
            MemWrite(ID, addr, data);
            addr := addr + addr_inc;
          else
            if next_char = LF or next_char = CR then
              -- If LF or CR, silently skip the character (DOS file in Unix)
              read(buf, next_char);
            else
              -- invalid Text, issue warning and skip rest of line
              Alert(mem_struct_ptr(ID).AlertLogID,
                    "MemoryPkg.FileReadX: Invalid text on line: " & to_string(line_num) &
                    "  Item: " & to_string(item_num) & ".  Skipping text: " & buf.all);
              exit ItemLoop;
            end if;
          end if;

        end loop ItemLoop;

      end loop ReadLineLoop;

      --      -- must read EndAddr-StartAddr number of words if both start and end specified
      --      if (StartAddr /= 0 or (not EndAddr) /= 0) and (Addr /= EndAddr) then
      --        Alert("MemoryPkg.FileReadH: insufficient data values", WARNING) ;
      --      end if ;
      file_close(MemFile);

    end FileReadX;

    ------------------------------------------------------------

    procedure FileReadH (
      -- Hexadecimal File Read
      ------------------------------------------------------------
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    ) is

      constant ID_CHECK_OK : boolean := IdOutOfRange(ID, "FileReadH");

    begin

      FileReadX(ID, FileName, HEX, StartAddr, EndAddr);

    end FileReadH;

    ------------------------------------------------------------
    -- Hexadecimal File Read

    procedure FileReadH (
      ------------------------------------------------------------
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector
    ) is

      constant ID_CHECK_OK : boolean           := IdOutOfRange(ID, "FileReadH");
      constant ADDR_WIDTH  : integer           := mem_struct_ptr(ID).AddrWidth;
      constant END_ADDR     : std_logic_vector := (ADDR_WIDTH - 1 downto 0 => '1');

    begin

      FileReadX(ID, FileName, HEX, StartAddr, END_ADDR);

    end FileReadH;

    ------------------------------------------------------------
    -- Hexadecimal File Read

    procedure FileReadH (
      ------------------------------------------------------------
      ID       : integer;
      FileName : string
    ) is

      constant ID_CHECK_OK : boolean           := IdOutOfRange(ID, "FileReadH");
      constant ADDR_WIDTH  : integer           := mem_struct_ptr(ID).AddrWidth;
      constant START_ADDR   : std_logic_vector := (ADDR_WIDTH - 1 downto 0 => '0');
      constant END_ADDR     : std_logic_vector := (ADDR_WIDTH - 1 downto 0 => '1');

    begin

      FileReadX(ID, FileName, HEX, START_ADDR, END_ADDR);

    end FileReadH;

    ------------------------------------------------------------
    -- Binary File Read

    procedure FileReadB (
      ------------------------------------------------------------
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    ) is

      constant ID_CHECK_OK : boolean := IdOutOfRange(ID, "FileReadB");

    begin

      FileReadX(ID, FileName, BINARY, StartAddr, EndAddr);

    end FileReadB;

    ------------------------------------------------------------
    -- Binary File Read

    procedure FileReadB (
      ------------------------------------------------------------
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector
    ) is

      constant ID_CHECK_OK : boolean           := IdOutOfRange(ID, "FileReadB");
      constant ADDR_WIDTH  : integer           := mem_struct_ptr(ID).AddrWidth;
      constant END_ADDR     : std_logic_vector := (ADDR_WIDTH - 1 downto 0 => '1');

    begin

      FileReadX(ID, FileName, BINARY, StartAddr, END_ADDR);

    end FileReadB;

    ------------------------------------------------------------
    -- Binary File Read

    procedure FileReadB (
      ------------------------------------------------------------
      ID       : integer;
      FileName : string
    ) is

      constant ID_CHECK_OK : boolean           := IdOutOfRange(ID, "FileReadB");
      constant ADDR_WIDTH  : integer           := mem_struct_ptr(ID).AddrWidth;
      constant START_ADDR   : std_logic_vector := (ADDR_WIDTH - 1 downto 0 => '0');
      constant END_ADDR     : std_logic_vector := (ADDR_WIDTH - 1 downto 0 => '1');

    begin

      FileReadX(ID, FileName, BINARY, START_ADDR, END_ADDR);

    end FileReadB;

    ------------------------------------------------------------
    -- PT Local
    -- Hexadecimal or Binary File Write

    procedure FileWriteX (
      ------------------------------------------------------------
      ID         : integer;
      FileName   : string;
      DataFormat : FileFormatType;
      StartAddr  : std_logic_vector;
      EndAddr    : std_logic_vector
    ) is

      constant ADDR_WIDTH  : integer := mem_struct_ptr(ID).AddrWidth;
      constant DATA_WIDTH  : integer := mem_struct_ptr(ID).DataWidth;
      constant BLOCK_WIDTH : integer := mem_struct_ptr(ID).BlockWidth;

      -- Format:
      --  @hh..h     -- Address in hex
      --  hhhhh      -- data one per line in either hex or binary as specified
      file MemFile : text open write_mode is FileName;
      alias normStartAddr     : std_logic_vector(StartAddr'length - 1 downto 0) is StartAddr;
      alias normEndAddr       : std_logic_vector(EndAddr'length - 1 downto 0) is EndAddr;
      variable start_block_addr : natural;
      variable end_block_addr   : natural;
      variable start_word_addr  : natural;
      variable end_word_addr    : natural;
      variable found_data      : boolean;
      variable buf            : line;
      variable data           : std_logic_vector(DATA_WIDTH - 1 downto 0);
      constant ALL_U           : std_logic_vector := (DATA_WIDTH - 1 downto 0 => 'U');

    begin

      if StartAddr'length /= ADDR_WIDTH and EndAddr'length /= ADDR_WIDTH then
        -- Check StartAddr and EndAddr Widths and Memory not initialized
        if (mem_struct_ptr(ID).MemArrayPtr = NULL) then
          Alert(mem_struct_ptr(ID).AlertLogID, "MemoryPkg.FileWriteX:  Memory not initialized, FileRead Ignored.", FAILURE);
        else
          AlertIf(mem_struct_ptr(ID).AlertLogID, StartAddr'length /= ADDR_WIDTH, "MemoryPkg.FileWriteX:  StartAddr'length: "
                  & to_string(StartAddr'length) &
                  " /= Memory Address Width: " & to_string(ADDR_WIDTH), FAILURE);
          AlertIf(mem_struct_ptr(ID).AlertLogID, EndAddr'length /= ADDR_WIDTH, "MemoryPkg.FileWriteX:  EndAddr'length: "
                  & to_string(EndAddr'length) &
                  " /= Memory Address Width: " & to_string(ADDR_WIDTH), FAILURE);
        end if;
        return;
      end if;

      if StartAddr > EndAddr then
        -- Only support ascending addresses
        Alert(mem_struct_ptr(ID).AlertLogID, "MemoryPkg.FileWriteX:  StartAddr: " & to_hxstring(StartAddr) &
              " > EndAddr: " & to_hxstring(EndAddr), FAILURE);
        return;
      end if;

      -- Slice out upper address to form block address
      if ADDR_WIDTH >= BLOCK_WIDTH then
        start_block_addr := to_integer(normStartAddr(ADDR_WIDTH - 1 downto BLOCK_WIDTH));
        end_block_addr   := to_integer(normEndAddr(ADDR_WIDTH - 1 downto BLOCK_WIDTH));
      else
        start_block_addr := 0;
        end_block_addr   := 0;
      end if;

      BlockAddrLoop : for block_addr in start_block_addr to end_block_addr loop

        next BlockAddrLoop when mem_struct_ptr(ID).MemArrayPtr(block_addr) = NULL;

        if block_addr = start_block_addr then
          start_word_addr := to_integer(normStartAddr(BLOCK_WIDTH - 1 downto 0));
        else
          start_word_addr := 0;
        end if;

        if block_addr = end_block_addr then
          end_word_addr := to_integer(normEndAddr(BLOCK_WIDTH - 1 downto 0));
        else
          end_word_addr := 2 ** BLOCK_WIDTH - 1;
        end if;

        found_data := FALSE;

        WordAddrLoop : for word_addr in start_word_addr to end_word_addr loop

          data := FromMemoryBaseType(mem_struct_ptr(ID).MemArrayPtr(block_addr)(word_addr), data'length);

          if MetaMatch(data, ALL_U) then
            found_data := FALSE;
          else
            if not found_data then
              -- Write Address
              write(buf, '@');
              hwrite(buf, to_slv(block_addr, ADDR_WIDTH - BLOCK_WIDTH) & to_slv(word_addr, BLOCK_WIDTH));
              writeline(MemFile, buf);
            end if;
            found_data := TRUE;
          end if;

          if found_data then  -- Write Data
            if DataFormat = HEX then
              hwrite(buf, data);
              writeline(MemFile, buf);
            else
              write(buf, data);
              writeline(MemFile, buf);
            end if;
          end if;

        end loop WordAddrLoop;

      end loop BlockAddrLoop;

      file_close(MemFile);

    end FileWriteX;

    ------------------------------------------------------------
    -- Hexadecimal File Write

    procedure FileWriteH (
      ------------------------------------------------------------
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    ) is

      constant ID_CHECK_OK : boolean := IdOutOfRange(ID, "FileWriteH");

    begin

      FileWriteX(ID, FileName, HEX, StartAddr, EndAddr);

    end FileWriteH;

    ------------------------------------------------------------
    -- Hexadecimal File Write

    procedure FileWriteH (
      ------------------------------------------------------------
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector
    ) is

      constant ID_CHECK_OK : boolean           := IdOutOfRange(ID, "FileWriteH");
      constant ADDR_WIDTH  : integer           := mem_struct_ptr(ID).AddrWidth;
      constant END_ADDR     : std_logic_vector := (ADDR_WIDTH - 1 downto 0 => '1');

    begin

      FileWriteX(ID, FileName, HEX, StartAddr, END_ADDR);

    end FileWriteH;

    ------------------------------------------------------------
    -- Hexadecimal File Write

    procedure FileWriteH (
      ------------------------------------------------------------
      ID       : integer;
      FileName : string
    ) is

      constant ID_CHECK_OK : boolean           := IdOutOfRange(ID, "FileWriteH");
      constant ADDR_WIDTH  : integer           := mem_struct_ptr(ID).AddrWidth;
      constant START_ADDR   : std_logic_vector := (ADDR_WIDTH - 1 downto 0 => '0');
      constant END_ADDR     : std_logic_vector := (ADDR_WIDTH - 1 downto 0 => '1');

    begin

      FileWriteX(ID, FileName, HEX, START_ADDR, END_ADDR);

    end FileWriteH;

    ------------------------------------------------------------
    -- Binary File Write

    procedure FileWriteB (
      ------------------------------------------------------------
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    ) is

      constant ID_CHECK_OK : boolean := IdOutOfRange(ID, "FileWriteB");

    begin

      FileWriteX(ID, FileName, BINARY, StartAddr, EndAddr);

    end FileWriteB;

    ------------------------------------------------------------
    -- Binary File Write

    procedure FileWriteB (
      ------------------------------------------------------------
      ID        : integer;
      FileName  : string;
      StartAddr : std_logic_vector
    ) is

      constant ID_CHECK_OK : boolean           := IdOutOfRange(ID, "FileWriteB");
      constant ADDR_WIDTH  : integer           := mem_struct_ptr(ID).AddrWidth;
      constant END_ADDR     : std_logic_vector := (ADDR_WIDTH - 1 downto 0 => '1');

    begin

      FileWriteX(ID, FileName, BINARY, StartAddr, END_ADDR);

    end FileWriteB;

    ------------------------------------------------------------
    -- Binary File Write

    procedure FileWriteB (
      ------------------------------------------------------------
      ID       : integer;
      FileName : string
    ) is

      constant ID_CHECK_OK : boolean           := IdOutOfRange(ID, "FileWriteB");
      constant ADDR_WIDTH  : integer           := mem_struct_ptr(ID).AddrWidth;
      constant START_ADDR   : std_logic_vector := (ADDR_WIDTH - 1 downto 0 => '0');
      constant END_ADDR     : std_logic_vector := (ADDR_WIDTH - 1 downto 0 => '1');

    begin

      FileWriteX(ID, FileName, BINARY, START_ADDR, END_ADDR);

    end FileWriteB;

    -- /////////////////////////////////////////
    -- /////////////////////////////////////////
    -- Structure Wide Methods
    -- /////////////////////////////////////////
    -- /////////////////////////////////////////
    ------------------------------------------------------------
    -- Erase the memory
    -- Used between independent pieces of a test
    -- to erase the all memory model contents, but
    -- keeps the memory size and infrastructure

    procedure MemErase is

    ------------------------------------------------------------

    begin

      for id in mem_struct_ptr'range loop

        MemErase(id);

      end loop;

    end procedure;

    ------------------------------------------------------------
    -- Destroys the entire data structure
    -- Usage:  At the end of the simulation to remove all
    -- memory used by data structure.
    -- Note, a normal simulator does this for you.
    -- You only need this if the simulator is broken.
    ------------------------------------------------------------
    -- PT Local

    procedure deallocate (ID : integer) is

    ------------------------------------------------------------

    begin

      MemErase(ID);
      deallocate(mem_struct_ptr(ID).MemArrayPtr);
      mem_struct_ptr(ID).AddrWidth  := -1;
      mem_struct_ptr(ID).DataWidth  := 1;
      mem_struct_ptr(ID).BlockWidth := 0;
    --! removed      -- deallocate(MemStructPtr(ID).Name) ;

    end procedure;

    procedure deallocate is
    begin

      for id in mem_struct_ptr'range loop

        deallocate(id);

      end loop;

    --! Deallocate not able to be called on MemoryStore - no accessor procedure
    --! if make directly visible, then do this, but otherwise no.
    --      deallocate(MemStructPtr) ;
    --      NumItems := 0 ;

    end procedure deallocate;

    -- /////////////////////////////////////////
    -- /////////////////////////////////////////
    -- Compatibility Methods
    -- /////////////////////////////////////////
    -- /////////////////////////////////////////
    ------------------------------------------------------------

    procedure MemInit (
      AddrWidth : in  integer;
      DataWidth : in  integer
    ) is

    ------------------------------------------------------------

    begin

      MemInit(MEM_STRUCT_PTR_LEFT, AddrWidth, DataWidth);

    end procedure MemInit;

    ------------------------------------------------------------

    procedure MemWrite (
      Addr : in  std_logic_vector;
      Data : in  std_logic_vector
    ) is

    ------------------------------------------------------------

    begin

      MemWrite(MEM_STRUCT_PTR_LEFT, Addr, Data);

    end procedure MemWrite;

    ------------------------------------------------------------

    procedure MemRead (
      ------------------------------------------------------------
      Addr : in   std_logic_vector;
      Data : out  std_logic_vector
    ) is
    begin

      MemRead(MEM_STRUCT_PTR_LEFT, Addr, Data);

    end procedure MemRead;

    ------------------------------------------------------------

    impure function MemRead (Addr  : std_logic_vector) return std_logic_vector is

      ------------------------------------------------------------
      constant DATA_WIDTH : integer := mem_struct_ptr(MEM_STRUCT_PTR_LEFT).DataWidth;

      variable data  : std_logic_vector(DATA_WIDTH - 1 downto 0);

    begin

      MemRead(MEM_STRUCT_PTR_LEFT, Addr, data);
      return data;

    end function MemRead;

    ------------------------------------------------------------

    procedure SetAlertLogID (A : AlertLogIDType) is

    ------------------------------------------------------------

    begin

      mem_struct_ptr(MEM_STRUCT_PTR_LEFT).AlertLogID := A;

    end procedure SetAlertLogID;

    ------------------------------------------------------------

    procedure SetAlertLogID (
      Name            : string;
      ParentID        : AlertLogIDType := OSVVM_MEMORY_ALERTLOG_ID;
      CreateHierarchy : Boolean        := TRUE
    ) is

    ------------------------------------------------------------

    begin

      mem_struct_ptr(MEM_STRUCT_PTR_LEFT).AlertLogID := GetAlertLogID(Name, ParentID, CreateHierarchy);

    end procedure SetAlertLogID;

    ------------------------------------------------------------

    impure function GetAlertLogID return AlertLogIDType is

    ------------------------------------------------------------

    begin

      return mem_struct_ptr(MEM_STRUCT_PTR_LEFT).AlertLogID;

    end function GetAlertLogID;

    ------------------------------------------------------------

    procedure FileReadH (
      -- Hexadecimal File Read
      ------------------------------------------------------------
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    ) is
    begin

      FileReadH(MEM_STRUCT_PTR_LEFT, FileName, StartAddr, EndAddr);

    end FileReadH;

    ------------------------------------------------------------

    procedure FileReadH (
      FileName  : string;
      StartAddr : std_logic_vector
    ) is

    -- Hexadecimal File Read
    ------------------------------------------------------------

    begin

      FileReadH(MEM_STRUCT_PTR_LEFT, FileName, StartAddr);

    end FileReadH;

    ------------------------------------------------------------

    procedure FileReadH (FileName : string) is

    -- Hexadecimal File Read
    ------------------------------------------------------------

    begin

      FileReadH(MEM_STRUCT_PTR_LEFT, FileName);

    end FileReadH;

    ------------------------------------------------------------

    procedure FileReadB (
      -- Binary File Read
      ------------------------------------------------------------
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    ) is
    begin

      FileReadB(MEM_STRUCT_PTR_LEFT, FileName, StartAddr, EndAddr);

    end FileReadB;

    ------------------------------------------------------------

    procedure FileReadB (
      FileName  : string;
      StartAddr : std_logic_vector
    ) is

    -- Binary File Read
    ------------------------------------------------------------

    begin

      FileReadB(MEM_STRUCT_PTR_LEFT, FileName, StartAddr);

    end FileReadB;

    ------------------------------------------------------------

    procedure FileReadB (FileName : string) is

    -- Binary File Read
    ------------------------------------------------------------

    begin

      FileReadB(MEM_STRUCT_PTR_LEFT, FileName);

    end FileReadB;

    ------------------------------------------------------------

    procedure FileWriteH (
      -- Hexadecimal File Write
      ------------------------------------------------------------
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    ) is
    begin

      FileWriteH(MEM_STRUCT_PTR_LEFT, FileName, StartAddr, EndAddr);

    end FileWriteH;

    ------------------------------------------------------------

    procedure FileWriteH (
      FileName  : string;
      StartAddr : std_logic_vector
    ) is

    -- Hexadecimal File Write
    ------------------------------------------------------------

    begin

      FileWriteH(MEM_STRUCT_PTR_LEFT, FileName, StartAddr);

    end FileWriteH;

    ------------------------------------------------------------

    procedure FileWriteH (FileName : string) is

    -- Hexadecimal File Write
    ------------------------------------------------------------

    begin

      FileWriteH(MEM_STRUCT_PTR_LEFT, FileName);

    end FileWriteH;

    ------------------------------------------------------------

    procedure FileWriteB (
      -- Binary File Write
      ------------------------------------------------------------
      FileName  : string;
      StartAddr : std_logic_vector;
      EndAddr   : std_logic_vector
    ) is
    begin

      FileWriteB(MEM_STRUCT_PTR_LEFT, FileName, StartAddr, EndAddr);

    end FileWriteB;

    ------------------------------------------------------------

    procedure FileWriteB (
      FileName  : string;
      StartAddr : std_logic_vector
    ) is

    -- Binary File Write
    ------------------------------------------------------------

    begin

      FileWriteB(MEM_STRUCT_PTR_LEFT, FileName, StartAddr);

    end FileWriteB;

    ------------------------------------------------------------

    procedure FileWriteB (FileName : string) is

    -- Binary File Write
    ------------------------------------------------------------

    begin

      FileWriteB(MEM_STRUCT_PTR_LEFT, FileName);

    end FileWriteB;

  end protected body MemoryPType;

  -- /////////////////////////////////////////
  -- /////////////////////////////////////////
  -- Singleton Data Structure
  -- /////////////////////////////////////////
  -- /////////////////////////////////////////
  shared variable memory_store : MemoryPType;

  ------------------------------------------------------------

  impure function NewID (
    Name                : String;
    AddrWidth           : integer;
    DataWidth           : integer;
    ParentID            : AlertLogIDType          := OSVVM_MEMORY_ALERTLOG_ID;
    ReportMode          : AlertLogReportModeType  := ENABLED;
    Search              : NameSearchType          := PRIVATE_NAME;
    PrintParent         : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
  ) return MemoryIDType is

    variable result : MemoryIDType;

  begin

    result.ID := memory_store.NewID(Name, AddrWidth, DataWidth, ParentID, ReportMode, Search, PrintParent);
    return result;

  end function NewID;

  ------------------------------------------------------------

  procedure MemWrite (
    ID   : MemoryIDType;
    Addr : std_logic_vector;
    Data : std_logic_vector
  ) is
  begin

    memory_store.MemWrite(ID.ID, Addr, Data);

  end procedure MemWrite;

  procedure MemRead (
    ID   : in MemoryIDType;
    Addr : in  std_logic_vector;
    Data : out std_logic_vector
  ) is
  begin

    memory_store.MemRead(ID.ID, Addr, Data);

  end procedure MemRead;

  impure function MemRead (
    ID    : MemoryIDType;
    Addr  : std_logic_vector
  ) return std_logic_vector is
  begin

    return memory_store.MemRead(ID.ID, Addr);

  end function MemRead;

  ------------------------------------------------------------

  procedure MemErase (ID : in MemoryIDType) is
  begin

    memory_store.MemErase(ID.ID);

  end procedure MemErase;

  ------------------------------------------------------------

  impure function GetAlertLogID (
    ID : in MemoryIDType
  ) return AlertLogIDType is
  begin

    return memory_store.GetAlertLogID(ID.ID);

  end function GetAlertLogID;

  ------------------------------------------------------------

  procedure FileReadH (    -- Hexadecimal File Read
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector;
    EndAddr   : std_logic_vector
  ) is
  begin

    memory_store.FileReadH(ID.ID, FileName, StartAddr, EndAddr);

  end procedure FileReadH;

  procedure FileReadH (
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector
  ) is
  begin

    memory_store.FileReadH(ID.ID, FileName, StartAddr);

  end procedure FileReadH;

  procedure FileReadH (
    ID       : MemoryIDType;
    FileName : string
  ) is
  begin

    memory_store.FileReadH(ID.ID, FileName);

  end procedure FileReadH;

  ------------------------------------------------------------

  procedure FileReadB (    -- Binary File Read
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector;
    EndAddr   : std_logic_vector
  ) is
  begin

    memory_store.FileReadB(ID.ID, FileName, StartAddr, EndAddr);

  end procedure FileReadB;

  procedure FileReadB (
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector
  ) is
  begin

    memory_store.FileReadB(ID.ID, FileName, StartAddr);

  end procedure FileReadB;

  procedure FileReadB (
    ID       : MemoryIDType;
    FileName : string
  ) is
  begin

    memory_store.FileReadB(ID.ID, FileName);

  end procedure FileReadB;

  ------------------------------------------------------------

  procedure FileWriteH (    -- Hexadecimal File Write
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector;
    EndAddr   : std_logic_vector
  ) is
  begin

    memory_store.FileWriteH(ID.ID, FileName, StartAddr, EndAddr);

  end procedure FileWriteH;

  procedure FileWriteH (
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector
  ) is
  begin

    memory_store.FileWriteH(ID.ID, FileName, StartAddr);

  end procedure FileWriteH;

  procedure FileWriteH (
    ID       : MemoryIDType;
    FileName : string
  ) is
  begin

    memory_store.FileWriteH(ID.ID, FileName);

  end procedure FileWriteH;

  ------------------------------------------------------------

  procedure FileWriteB (    -- Binary File Write
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector;
    EndAddr   : std_logic_vector
  ) is
  begin

    memory_store.FileWriteB(ID.ID, FileName, StartAddr, EndAddr);

  end procedure FileWriteB;

  procedure FileWriteB (
    ID        : MemoryIDType;
    FileName  : string;
    StartAddr : std_logic_vector
  ) is
  begin

    memory_store.FileWriteB(ID.ID, FileName, StartAddr);

  end procedure FileWriteB;

  procedure FileWriteB (
    ID       : MemoryIDType;
    FileName : string
  ) is
  begin

    memory_store.FileWriteB(ID.ID, FileName);

  end procedure FileWriteB;

end MemoryGenericPkg;
