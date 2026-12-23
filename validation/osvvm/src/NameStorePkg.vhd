--
  --  File Name:         NameStorePkg.vhd
  --  Design Unit Name:  NameStorePkg
  --  Revision:          STANDARD VERSION
  --
  --  Maintainer:        Jim Lewis      email:  jim@synthworks.com
  --  Contributor(s):
  --     Jim Lewis          SynthWorks
  --
  --
  --  Package Defines
  --      Data structure for name.
  --
  --  Developed for:
  --        SynthWorks Design Inc.
  --        VHDL Training Classes
  --        11898 SW 128th Ave.  Tigard, Or  97223
  --        http://www.SynthWorks.com
  --
  --  Revision History:
  --    Date      Version    Description
  --    10/2022   2022.10    Changed enum value PRIVATE to PRIVATE_NAME due to VHDL-2019 keyword conflict.
  --    02/2022   2022.02    Updated NewID for Updated NewID and Find with ParentID and Search.
  --                         Supports searching in CoveragePkg, ScoreboardGenericPkg, and MemoryPkg.
  --    06/2021   2021.06    Initial revision.  Derrived from NamePkg.vhd
  --
  --
  --  This file is part of OSVVM.
  --
  --  Copyright (c) 2021-2022 by SynthWorks Design Inc.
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
  use work.ResolutionPkg.all;
  use work.AlertLogPkg.all;

-- Associate identifiers with names in a shared store.
package NameStorePkg is

  type NameIDType is record
    ID : integer_max;
  end record NameIDType;

  alias NameStoreIDType is NameIDType;

  type NameIDArrayType is array (integer range <>) of NameIDType;

  type NameSearchType is (PRIVATE_NAME, NAME, NAME_AND_PARENT, NAME_AND_PARENT_ELSE_PRIVATE);

  constant ID_NOT_FOUND : NameIDType := (ID => -1);

  ------------------------------------------------------------

  impure function NewID (
    iName    : String;
    ParentID : AlertLogIdType := ALERTLOG_BASE_ID;
    Search   : NameSearchType := NAME
  ) return NameIDType;

  ------------------------------------------------------------

  procedure Set (
    ID       : NameIDType;
    iName    : String;
    ParentID : AlertLogIdType := ALERTLOG_BASE_ID;
    Search   : NameSearchType := NAME
  );

  impure function Get (
    ID : NameIDType;
    DefaultName : string := ""
  ) return string;

  ------------------------------------------------------------

  impure function Find (
    iName    : String;
    ParentID : AlertLogIdType := ALERTLOG_BASE_ID;
    Search   : NameSearchType := NAME
  ) return NameIDType;

  impure function GetOpt (ID : NameIDType) return string;

  impure function IsSet (ID : NameIDType) return boolean;

  procedure Clear (ID : NameIDType); -- clear name

  procedure Deallocate (ID : NameIDType); -- effectively alias to clear name

  ------------------------------------------------------------
  -- Helper function for NewID in data structures

  function ResolveSearch (
    UniqueParent : boolean;
    Search       : NameSearchType
  ) return NameSearchType;

  type NameStorePType is protected

    ------------------------------------------------------------

    impure function NewID (
      iName    : String;
      ParentID : AlertLogIdType := ALERTLOG_BASE_ID;
      Search   : NameSearchType := NAME
    ) return integer;

    ------------------------------------------------------------

    procedure Set (
      ID       : integer;
      iName    : String;
      ParentID : AlertLogIdType := ALERTLOG_BASE_ID;
      Search   : NameSearchType := NAME
    );

    impure function Get (
      ID : integer;
      DefaultName : string := ""
    ) return string;

    ------------------------------------------------------------

    impure function Find (
      iName    : String;
      ParentID : AlertLogIdType := ALERTLOG_BASE_ID;
      Search   : NameSearchType := NAME
    ) return integer;

    impure function GetOpt (ID : integer) return string;

    impure function IsSet (ID : integer) return boolean;

    procedure Clear (ID : integer); -- clear name

    procedure Deallocate (ID : integer); -- effectively alias to clear name
  end protected NameStorePType;

end package NameStorePkg;

--- ///////////////////////////////////////////////////////////////////////////
--- ///////////////////////////////////////////////////////////////////////////
--- ///////////////////////////////////////////////////////////////////////////

-- Grow the name table on demand and manage the strings in each entry.

package body NameStorePkg is

  type NameStorePType is protected body

    type NameItemRecType is record
      Name     : Line;
      ParentID : AlertLogIDType;
      Search   : NameSearchType;
    end record NameItemRecType;

    type NameArrayType is array (integer range <>) of NameItemRecType;

    type NameArrayPtrType is access NameArrayType;

    --    type  LineArrayType    is array (integer range <>) of Line ;
    --    type  LineArrayPtrType is access LineArrayType ;
    --    variable NameArrayPtr   : LineArrayPtrType ;

    variable name_array_ptr : NameArrayPtrType;
    variable num_items      : integer := 0;
    --    constant MIN_NUM_ITEMS  : integer := 4 ; -- Temporarily small for testing
    constant MIN_NUM_ITEMS : integer := 32; -- Min amount to resize array

    ------------------------------------------------------------
    -- Package Local

    function NormalizeArraySize (
      NewNumItems : integer;
      MinNumItems : integer
    ) return integer is

      ------------------------------------------------------------
      variable norm_num_items : integer;
      variable mod_num_items  : integer;

    begin

      norm_num_items := NewNumItems;
      mod_num_items  := NewNumItems mod MinNumItems;

      if mod_num_items > 0 then
        norm_num_items := norm_num_items + (MinNumItems - mod_num_items);
      end if;

      return norm_num_items;

    end function NormalizeArraySize;

    ------------------------------------------------------------
    -- Package Local

    procedure GrowNumberItems (
      ------------------------------------------------------------
      variable ItemArrayPtr : inout NameArrayPtrType;
      variable NumItems     : inout integer;
      constant GrowAmount   : in integer;
      constant MinNumItems  : in integer
    ) is

      variable old_item_array_ptr  : NameArrayPtrType;
      --!!Xc      constant NewNumItems      : integer := NumItems + GrowAmount ;
      --!!Xc      constant NewSize : integer := NormalizeArraySize(NewNumItems, MinNumItems) ;
      variable new_num_items  : integer;
      variable new_size      : integer;

    begin

      new_num_items := NumItems + GrowAmount;
      new_size      := NormalizeArraySize(new_num_items, MinNumItems);

      if ItemArrayPtr = NULL then
        ItemArrayPtr := new NameArrayType(1 to new_size);
      elsif new_num_items > ItemArrayPtr'length then
        old_item_array_ptr              := ItemArrayPtr;
        ItemArrayPtr                    := new NameArrayType(1 to new_size);
        ItemArrayPtr.all(1 to NumItems) := old_item_array_ptr.all(1 to NumItems);
        deallocate(old_item_array_ptr);
      end if;

      NumItems := new_num_items;

    end procedure GrowNumberItems;

    ------------------------------------------------------------

    impure function NewID (
      ------------------------------------------------------------
      iName    : String;
      ParentID : AlertLogIdType := ALERTLOG_BASE_ID;
      Search   : NameSearchType := NAME
    ) return integer is
    begin

      GrowNumberItems(name_array_ptr, num_items, 1, MIN_NUM_ITEMS);
      Set(num_items, iName, ParentID, Search);
      return num_items;

    end function NewID;

    ------------------------------------------------------------

    procedure Set (
      ------------------------------------------------------------
      ID       : integer;
      iName    : String;
      ParentID : AlertLogIdType := ALERTLOG_BASE_ID;
      Search   : NameSearchType := NAME
    ) is
    begin

      deallocate(name_array_ptr(ID).Name);
      name_array_ptr(ID).Name     := new string'(iName);
      name_array_ptr(ID).Search   := Search;
      name_array_ptr(ID).ParentID := ParentID;

    end procedure Set;

    ------------------------------------------------------------

    impure function Get (
      ID : integer;
      DefaultName : string := ""
    ) return string is

    ------------------------------------------------------------

    begin

      if name_array_ptr(ID).Name = NULL then
        return DefaultName;
      else
        return name_array_ptr(ID).Name.all;
      end if;

    end function Get;

    ------------------------------------------------------------
    -- Local

    impure function FindName (iName : String) return integer is

    ------------------------------------------------------------

    begin

      for id in 1 to num_items loop

        -- skip if private
        next when name_array_ptr(id).Search = PRIVATE_NAME;
        -- find Name
        if iName = name_array_ptr(id).Name.all then
          return id;
        end if;

      end loop;

      return ID_NOT_FOUND.ID;

    end function FindName;

    ------------------------------------------------------------
    -- Local

    impure function FindNameAndParent (
      iName : String;
      ParentID : AlertLogIdType
    ) return integer is

    ------------------------------------------------------------

    begin

      for id in 1 to num_items loop

        -- skip if private
        next when name_array_ptr(id).Search = PRIVATE_NAME;
        -- find Name and Parent
        if iName = name_array_ptr(id).Name.all and (ParentID = name_array_ptr(id).ParentID or name_array_ptr(id).Search = NAME) then
          return id;
        end if;

      end loop;

      return ID_NOT_FOUND.ID;

    end function FindNameAndParent;

    ------------------------------------------------------------

    impure function Find (
      ------------------------------------------------------------
      iName    : String;
      ParentID : AlertLogIdType := ALERTLOG_BASE_ID;
      Search   : NameSearchType := NAME
    ) return integer is
    begin

      case Search is

        when PRIVATE_NAME =>       return ID_NOT_FOUND.ID;

        when NAME =>       return FindName(iName);

        when others =>       return FindNameAndParent(iName, ParentID);

      end case;

    end function Find;

    ------------------------------------------------------------

    impure function GetOpt (ID : integer) return string is

    ------------------------------------------------------------

    begin

      if name_array_ptr(ID).Name = NULL then
        return NUL & "";
      else
        return name_array_ptr(ID).Name.all;
      end if;

    end function GetOpt;

    ------------------------------------------------------------

    impure function IsSet (ID : integer) return boolean is

    ------------------------------------------------------------

    begin

      return name_array_ptr(ID).Name /= NULL;

    end function IsSet;

    ------------------------------------------------------------

    procedure Clear (ID : integer) is

    ------------------------------------------------------------

    begin

      deallocate(name_array_ptr(ID).Name);

    end procedure Clear;

    ------------------------------------------------------------

    procedure Deallocate (ID : integer) is

    ------------------------------------------------------------

    begin

      Clear(ID);

    end procedure Deallocate;

  end protected body NameStorePType;

  -- /////////////////////////////////////////
  -- /////////////////////////////////////////
  -- Singleton Data Structure
  -- /////////////////////////////////////////
  -- /////////////////////////////////////////
  shared variable name_store : NameStorePType;

  ------------------------------------------------------------

  impure function NewID (
    ------------------------------------------------------------
    iName    : String;
    ParentID : AlertLogIdType := ALERTLOG_BASE_ID;
    Search   : NameSearchType := NAME
  ) return NameIDType is

    variable result : NameIDType;

  begin

    result.ID := name_store.NewID(iName);
    return result;

  end function NewID;

  ------------------------------------------------------------

  procedure Set (
    ------------------------------------------------------------
    ID       : NameIDType;
    iName    : String;
    ParentID : AlertLogIdType := ALERTLOG_BASE_ID;
    Search   : NameSearchType := NAME
  ) is
  begin

    name_store.set(ID.ID, iName);

  end procedure Set;

  ------------------------------------------------------------

  impure function Get (
    ID : NameIDType;
    DefaultName : string := ""
  ) return string is

  ------------------------------------------------------------

  begin

    return name_store.Get(ID.ID, DefaultName);

  end function Get;

  ------------------------------------------------------------

  impure function Find (
    ------------------------------------------------------------
    iName    : String;
    ParentID : AlertLogIdType := ALERTLOG_BASE_ID;
    Search   : NameSearchType := NAME
  ) return NameIDType is
  begin

    return NameIDType'(ID => name_store.Find(iName));

  end function Find;

  ------------------------------------------------------------

  impure function GetOpt (ID : NameIDType) return string is

  ------------------------------------------------------------

  begin

    return name_store.Get(ID.ID);

  end function GetOpt;

  ------------------------------------------------------------

  impure function IsSet (ID : NameIDType) return boolean is

  ------------------------------------------------------------

  begin

    return name_store.IsSet(ID.ID);

  end function IsSet;

  ------------------------------------------------------------

  procedure Clear (ID : NameIDType) is

  ------------------------------------------------------------

  begin

    name_store.Clear(ID.ID);

  end procedure Clear;

  ------------------------------------------------------------

  procedure Deallocate (ID : NameIDType) is

  ------------------------------------------------------------

  begin

    name_store.Clear(ID.ID);

  end procedure Deallocate;

  ------------------------------------------------------------
  -- Helper function for NewID in data structures

  function ResolveSearch (
    ------------------------------------------------------------
    UniqueParent : boolean;
    Search       : NameSearchType
  ) return NameSearchType is

    variable result : NameSearchType;

  begin

    if search = NAME_AND_PARENT_ELSE_PRIVATE then
      result := NAME_AND_PARENT when UniqueParent else PRIVATE_NAME;
    else
      result := Search;
    end if;

    return result;

  end function ResolveSearch;

end package body NameStorePkg;
