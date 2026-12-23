--
  --  File Name:         TextUtilPkg.vhd
  --  Design Unit Name:  TextUtilPkg
  --  Revision:          STANDARD VERSION
  --
  --  Maintainer:        Jim Lewis      email:  jim@synthworks.com
  --  Contributor(s):
  --     Jim Lewis      jim@synthworks.com
  --
  --
  --  Description:
  --        Shared Utilities for handling text files
  --
  --
  --  Developed for:
  --        SynthWorks Design Inc.
  --        VHDL Training Classes
  --        11898 SW 128th Ave.  Tigard, Or  97223
  --        http://www.SynthWorks.com
  --
  --  Revision History:
  --    Date      Version    Description
  --    08/2022   2022.08    Added IsHexOrStdLogic.  Updated ReadHexToken to support reading "UWLH-"
  --    02/2022   2022.02    Updated to_hxstring to print U, X, Z, W, - when there are 4 in a row and ? for mixed meta
  --                         Added Justify that aligns LEFT, RIGHT, and CENTER with parameters in a sensible order.
  --    01/2022   2022.01    Added to_hxstring - based on hxwrite (in TbUtilPkg prior to release)
  --    08/2020   2020.08    Added ReadUntilDelimiterOrEOL and FindDelimiter
  --    01/2020   2020.01    Updated Licenses to Apache
  --    11/2016   2016.11    Added IsUpper, IsLower, to_upper, to_lower
  --    01/2016   2016.01    Update for L.all(L'left)
  --    01/2015   2015.05    Initial revision
  --
  --
  --  This file is part of OSVVM.
  --
  --  Copyright (c) 2015 - 2020 by SynthWorks Design Inc.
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

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Declare conversion and text file utilities for simulation.
package TextUtilPkg is

  ------------------------------------------------------------

  function IsUpper (constant Char : character) return boolean;

  function IsLower (constant Char : character) return boolean;

  function to_lower (constant Char : character) return character;

  function to_lower (constant Str : string) return string;

  function to_upper (constant Char : character) return character;

  function to_upper (constant Str : string) return string;

  function IsHex (constant Char : character) return boolean;

  function IsHexOrStdLogic (constant Char : character) return boolean;

  function IsNumber (constant Char : character) return boolean;

  function IsNumber (Name : string) return boolean;

  function isstd_logic (constant Char : character) return boolean;

  -- Crutch until VHDL-2019 conditional initialization

  function IfElse (
    Expr : boolean;
    A : string;
    B : string
  ) return string;

  ------------------------------------------------------------

  procedure SkipWhiteSpace (
    ------------------------------------------------------------
    variable L     : inout line;
    variable Empty : out   boolean
  );

  procedure SkipWhiteSpace (variable L : inout line);

  ------------------------------------------------------------

  procedure EmptyOrCommentLine (
    ------------------------------------------------------------
    variable L                : inout  line;
    variable Empty            : inout  boolean;
    variable MultiLineComment : inout  boolean
  );

  ------------------------------------------------------------

  procedure ReadUntilDelimiterOrEOL (
    ------------------------------------------------------------
    variable L         : inout line;
    variable Name      : inout line;
    constant Delimiter : in    character;
    variable ReadValid : out   boolean
  );

  ------------------------------------------------------------

  procedure FindDelimiter (
    ------------------------------------------------------------
    variable L         : inout line;
    constant Delimiter : in    character;
    variable Found     : out   boolean
  );

  ------------------------------------------------------------

  procedure ReadHexToken (
    -- Reads Upto Result'length values, less is ok.
    -- Does not skip white space
    ------------------------------------------------------------
    variable L      : inout line;
    variable Result : out   std_logic_vector;
    variable StrLen : out   integer
  );

  ------------------------------------------------------------

  procedure ReadBinaryToken (
    -- Reads Upto Result'length values, less is ok.
    -- Does not skip white space
    ------------------------------------------------------------
    variable L      : inout line;
    variable Result : out   std_logic_vector;
    variable StrLen : out   integer
  );

  ------------------------------------------------------------
  -- to_hxstring
  --   print in hex.  If string contains X, then also print in binary
  ------------------------------------------------------------

  function to_hxstring (A : std_ulogic_vector) return string;

  function to_hxstring (A : unsigned) return string;

  function to_hxstring (A : signed) return string;

  ------------------------------------------------------------
  -- Justify
  --   w/ Fill Character
  --   w/o Fill character, Parameter order & names sensible
  ------------------------------------------------------------

  type AlignType is (RIGHT, LEFT, CENTER);

  function Justify (
    S       : string;
    Amount  : natural;
    Align   : AlignType := LEFT
  ) return string;

  function Justify (
    S       : string;
    Fill    : character;
    Amount  : natural;
    Align   : AlignType := LEFT
  ) return string;

  ------------------------------------------------------------
  -- FileExists
  --    Return TRUE if file exists
  ------------------------------------------------------------

  impure function FileExists (FileName : string) return boolean;

end TextUtilPkg;

--- ///////////////////////////////////////////////////////////////////////////
--- ///////////////////////////////////////////////////////////////////////////
--- ///////////////////////////////////////////////////////////////////////////

-- Read and format the text exchanged by OSVVM services.

package body TextUtilPkg is

  type stdulogic_indexby_stdulogic is array (std_ulogic) of std_ulogic;

  constant LOWER_TO_UPPER_OFFSET : integer := character'pos('a') - character'pos('A');

  ------------------------------------------------------------

  function "-" (
    R : character;
    L : integer
  ) return character is

  ------------------------------------------------------------

  begin

    return character'val(character'pos(R) - L);

  end function "-";

  ------------------------------------------------------------

  function "+" (
    R : character;
    L : integer
  ) return character is

  ------------------------------------------------------------

  begin

    return character'val(character'pos(R) + L);

  end function "+";

  ------------------------------------------------------------

  function IsUpper (constant Char : character) return boolean is

  ------------------------------------------------------------

  begin

    if Char >= 'A' and Char <= 'Z' then
      return TRUE;
    else
      return FALSE;
    end if;

  end function IsUpper;

  ------------------------------------------------------------

  function IsLower (constant Char : character) return boolean is

  ------------------------------------------------------------

  begin

    if Char >= 'a' and Char <= 'z' then
      return TRUE;
    else
      return FALSE;
    end if;

  end function IsLower;

  ------------------------------------------------------------

  function to_lower (constant Char : character) return character is

  ------------------------------------------------------------

  begin

    if IsUpper(Char) then
      return Char + LOWER_TO_UPPER_OFFSET;
    else
      return Char;
    end if;

  end function to_lower;

  ------------------------------------------------------------

  function to_lower (constant Str : string) return string is

    ------------------------------------------------------------
    variable result : string(Str'range);

  begin

    for i in Str'range loop

      result(i) := to_lower(Str(i));

    end loop;

    return result;

  end function to_lower;

  ------------------------------------------------------------

  function to_upper (constant Char : character) return character is

  ------------------------------------------------------------

  begin

    if IsLower(Char) then
      return Char - LOWER_TO_UPPER_OFFSET;
    else
      return Char;
    end if;

  end function to_upper;

  ------------------------------------------------------------

  function to_upper (constant Str : string) return string is

    ------------------------------------------------------------
    variable result : string(Str'range);

  begin

    for i in Str'range loop

      result(i) := to_upper(Str(i));

    end loop;

    return result;

  end function to_upper;

  ------------------------------------------------------------

  function IsHex (constant Char : character) return boolean is

  ------------------------------------------------------------

  begin

    case Char is

      when '0' to '9' =>   return TRUE;

      when 'a' to 'f' =>   return TRUE;

      when 'A' to 'F' =>   return TRUE;

      when others =>   return FALSE;

    end case;

  end function IsHex;

  ------------------------------------------------------------

  function IsHexOrStdLogic (constant Char : character) return boolean is

  ------------------------------------------------------------

  begin

    case Char is

      when '0' to '9' =>   return TRUE;

      when 'a' to 'f' =>   return TRUE;

      when 'A' to 'F' =>   return TRUE;

      when 'U' | 'X' | 'Z' | 'W' | 'L' | 'H' | '-' => return TRUE;

      when others =>   return FALSE;

    end case;

  end function IsHexOrStdLogic;

  ------------------------------------------------------------

  function IsNumber (constant Char : character) return boolean is

  ------------------------------------------------------------

  begin

    return Char >= '0' and Char <= '9';

  end function IsNumber;

  ------------------------------------------------------------

  function IsNumber (Name : string) return boolean is

  ------------------------------------------------------------

  begin

    for i in Name'range loop

      if not IsNumber(Name(i)) then
        return FALSE;
      end if;

    end loop;

    return TRUE;

  end function IsNumber;

  ------------------------------------------------------------

  function isstd_logic (constant Char : character) return boolean is

  ------------------------------------------------------------

  begin

    case Char is

      when 'U' | 'X' | '0' | '1' | 'Z' | 'W' | 'L' | 'H' | '-' =>

        return TRUE;

      when others =>

        return FALSE;

    end case;

  end function isstd_logic;

  ------------------------------------------------------------

  function IfElse (
    Expr : boolean;
    A : string;
    B : string
  ) return string is

  ------------------------------------------------------------

  begin

    if Expr then
      return A;
    else
      return B;
    end if;

  end function IfElse;

  --  ------------------------------------------------------------
  --  function iscomment (constant Char : character ) return boolean is
  --  ------------------------------------------------------------
  --  begin
  --    case Char is
  --      when '#' | '/' | '-'  =>
  --        return TRUE ;
  --      when others =>
  --        return FALSE ;
  --    end case ;
  --  end function iscomment ;

  ------------------------------------------------------------

  procedure SkipWhiteSpace (
    ------------------------------------------------------------
    variable L     : inout line;
    variable Empty : out   boolean
  ) is

    variable valid : boolean;
    variable char  : character;
    constant NBSP  : CHARACTER := CHARACTER'val(160);  -- space character

  begin

    Empty := TRUE;

    WhiteSpLoop : while L /= null and L.all'length > 0 loop

      if (L.all(L'left) = ' ' or L.all(L'left) = NBSP or L.all(L'left) = HT) then
        read (L, char, valid);
        exit when not valid;
      else
        Empty := FALSE;
        return;
      end if;

    end loop WhiteSpLoop;

  end procedure SkipWhiteSpace;

  ------------------------------------------------------------

  procedure SkipWhiteSpace (
    ------------------------------------------------------------
    variable L : inout line
  ) is

    variable empty : boolean;

  begin

    SkipWhiteSpace(L, empty);

  end procedure SkipWhiteSpace;

  ------------------------------------------------------------
  -- Package Local

  procedure FindCommentEnd (
    ------------------------------------------------------------
    variable L                : inout line;
    variable Empty            : out   boolean;
    variable MultiLineComment : inout boolean
  ) is

    variable valid : boolean;
    variable char  : character;

  begin

    MultiLineComment := TRUE;
    Empty            := TRUE;

    FindEndOfCommentLoop : while L /= null and L.all'length > 1 loop

      read(L, char, valid);

      if char = '*' and L.all(L'left) = '/' then
        read(L, char, valid);
        Empty            := FALSE;
        MultiLineComment := FALSE;
        exit FindEndOfCommentLoop;
      end if;

    end loop;

  end procedure FindCommentEnd;

  ------------------------------------------------------------

  procedure EmptyOrCommentLine (
    ------------------------------------------------------------
    variable L                : inout  line;
    variable Empty            : inout  boolean;
    variable MultiLineComment : inout  boolean
  ) is

    variable valid : boolean;
    variable next2_char  : string(1 to 2);
    constant NBSP  : CHARACTER := CHARACTER'val(160);  -- space character

  begin

    if MultiLineComment then
      FindCommentEnd(L, Empty, MultiLineComment);
    end if;

    EmptyCheckLoop : while not MultiLineComment loop

      SkipWhiteSpace(L, Empty);
      exit when Empty; -- line null or 0 in length detected by SkipWhite

      Empty := TRUE;

      exit when L.all(L'left) = '#'; -- shell style comment

      if L.all'length >= 2 then
        if L'ascending then
          next2_char := L.all(L'left to L'left + 1);
        else
          next2_char := L.all(L'left downto L'left - 1);
        end if;
        exit when next2_char = "//"; -- C style comment
        exit when next2_char = "--"; -- VHDL style comment

        if next2_char = "/*" then   -- C style multi line comment
          FindCommentEnd(L, Empty, MultiLineComment);
          exit when Empty;
          next EmptyCheckLoop; -- Found end of comment, restart processing line
        end if;
      end if;

      Empty := FALSE;
      exit;

    end loop EmptyCheckLoop;

  end procedure EmptyOrCommentLine;

  ------------------------------------------------------------

  procedure ReadUntilDelimiterOrEOL (
    ------------------------------------------------------------
    variable L         : inout line;
    variable Name      : inout line;
    constant Delimiter : in    character;
    variable ReadValid : out   boolean
  ) is

    variable name_str   : string(1 to L'length);
    variable read_len   : integer := 1;
    variable good      : boolean;

  begin

    ReadValid := TRUE;

    for i in name_str'range loop

      Read(L, name_str(i), good);
      ReadValid := ReadValid and good;

      if name_str(i) = Delimiter then
        -- Read(L, NameStr(1 to i), ReadValid) ;
        Name := new string'(name_str(1 to i - 1));
        exit;
      elsif i = name_str'length then
        -- Read(L, NameStr(1 to i), ReadValid) ;
        Name := new string'(name_str(1 to i));
        exit;
      end if;

    end loop;

  end procedure ReadUntilDelimiterOrEOL;

  ------------------------------------------------------------

  procedure FindDelimiter (
    ------------------------------------------------------------
    variable L         : inout line;
    constant Delimiter : in    character;
    variable Found     : out   boolean
  ) is

    variable char       : Character;
    variable read_valid  : boolean;

  begin

    Found := FALSE;

    ReadLoop : loop

      if Delimiter /= ' ' then
        SkipWhiteSpace(L);
      end if;

      Read(L, char, read_valid);
      exit when read_valid = FALSE or char /= Delimiter;
      Found := TRUE;
      exit;

    end loop;

  end procedure FindDelimiter;

  ------------------------------------------------------------

  procedure ReadHexToken (
    -- Reads Upto Result'length values, less is ok.
    -- Does not skip white space
    ------------------------------------------------------------
    variable L      : inout line;
    variable Result : out   std_logic_vector;
    variable StrLen : out   integer
  ) is

    constant NUM_HEX_CHARS   : integer := (Result'length + 3) / 4;
    constant RESULT_NORM_LEN : integer := NUM_HEX_CHARS * 4;

    variable next_char      : character;
    variable char_count     : integer;
    variable return_val     : std_logic_vector(RESULT_NORM_LEN - 1 downto 0);
    variable read_val       : std_logic_vector(3 downto 0);
    variable read_val_sl     : std_logic;
    variable read_valid     : boolean;

  begin

    return_val := (others => '0');
    char_count := 0;

    ReadLoop : while L /= null and L.all'length > 0 loop

      next_char := L.all(L'left);
      --      if ishex(NextChar) or NextChar = 'X' or NextChar = 'Z' then
      if IsHexOrStdLogic(next_char) then
        -- Currently hread only handles X or Z
        if IsHex(next_char) then
          hread(L, read_val, read_valid);
        else
          read(L, read_val_sl, read_valid);
          read_val := read_val_sl & read_val_sl & read_val_sl & read_val_sl;
        end if;
        return_val := return_val(RESULT_NORM_LEN - 5 downto 0) & read_val;
        char_count := char_count + 1;
        exit ReadLoop when char_count >= NUM_HEX_CHARS;
      elsif next_char = '_' then
        read(L, next_char, read_valid);
      else
        exit;
      end if;

    end loop ReadLoop;

    if char_count >= NUM_HEX_CHARS then
      StrLen := Result'length;
    else
      StrLen := char_count * 4;
    end if;

    Result := return_val(Result'length - 1 downto 0);

  end procedure ReadHexToken;

  ------------------------------------------------------------

  procedure ReadBinaryToken (
    -- Reads Upto Result'length values, less is ok.
    -- Does not skip white space
    ------------------------------------------------------------
    variable L      : inout line;
    variable Result : out   std_logic_vector;
    variable StrLen : out   integer
  ) is

    variable next_char       : character;
    variable char_count      : integer;
    variable read_val        : std_logic;
    variable return_val      : std_logic_vector(Result'length - 1 downto 0);
    variable read_valid      : boolean;

  begin

    return_val := (others => '0');
    char_count := 0;

    ReadLoop : while L /= null and L.all'length > 0 loop

      next_char := L.all(L'left);

      if isstd_logic(next_char) then
        read(L, read_val, read_valid);
        return_val := return_val(Result'length - 2 downto 0) & read_val;
        char_count := char_count + 1;
        exit ReadLoop when char_count >= Result'length;
      elsif next_char = '_' then
        read(L, next_char, read_valid);
      else
        exit;
      end if;

    end loop ReadLoop;

    StrLen := char_count;
    Result := return_val;

  end procedure ReadBinaryToken;

  ------------------------------------------------------------
  -- RemoveHLTable
  --   Convert L to 0 and H to 1, and nothing else
  ------------------------------------------------------------
  constant REMOVE_HL_TABLE : stdulogic_indexby_stdulogic := ('U'   => 'U', 'X'   => 'X', '0'   => '0', '1'   => '1', 'Z'   => 'Z', 'W'   => 'W', 'L'   => '0', 'H'   => '1', '-'   => '-');

  ------------------------------------------------------------
  -- local

  function RemoveHL (A : std_ulogic_vector) return std_ulogic_vector is

    ------------------------------------------------------------
    --    variable result : A'subtype ;
    variable result : std_ulogic_vector(A'range);

  begin

    for i in result'range loop

      result(i) := REMOVE_HL_TABLE(A(i));

    end loop;

    return result;

  end function RemoveHL;

  ------------------------------------------------------------
  -- local_to_hxstring

  function local_to_hxstring (
    A : std_ulogic_vector;
    IsSigned : Boolean := TRUE
  ) return string is

    -- Code based on to_hstring from std_logic_1164-body.vhd
    -- Copyright 2019 IEEE P1076 WG Authors
    -- License:  Apache License 2.0 - same as this package
    ------------------------------------------------------------
    constant STRING_LEN : integer := (A'length + 3) / 4;

    variable result       : string(1 to STRING_LEN);
    constant EXTEND_A_LEN : integer := STRING_LEN * 4;

    variable extended_a   : std_ulogic_vector(1 to EXTEND_A_LEN);
    variable pad_a        : std_ulogic_vector(1 to EXTEND_A_LEN - A'length);
    variable hex_val      : std_ulogic_vector(1 to 4);
    variable print_binary : boolean := FALSE;

  begin

    if A'length = 0 then
      return "";
    end if;

    if IsSigned or is_x(A(A'left)) then
      pad_a := (others => A(A'left));
    else
      pad_a := (others => '0');
    end if;

    extended_a := RemoveHL(pad_a & A);

    for i in result'range loop

      hex_val := extended_a(4 * i - 3 to 4 * i);

      case hex_val is

        when X"0" => result(i) := '0';

        when X"1" => result(i) := '1';

        when X"2" => result(i) := '2';

        when X"3" => result(i) := '3';

        when X"4" => result(i) := '4';

        when X"5" => result(i) := '5';

        when X"6" => result(i) := '6';

        when X"7" => result(i) := '7';

        when X"8" => result(i) := '8';

        when X"9" => result(i) := '9';

        when X"A" => result(i) := 'A';

        when X"B" => result(i) := 'B';

        when X"C" => result(i) := 'C';

        when X"D" => result(i) := 'D';

        when X"E" => result(i) := 'E';

        when X"F" => result(i) := 'F';

        when "UUUU" => result(i) := 'U';

        when "XXXX" => result(i) := 'X';

        when "ZZZZ" => result(i) := 'Z';

        when "WWWW" => result(i) := 'W';

        when "----" => result(i) := '-';

        when others => result(i) := '?';  print_binary := TRUE;

      end case;

    end loop;

    if print_binary then
      return result & " (" & to_string(A) & ")";
    else
      return result;
    end if;

  end function local_to_hxstring;

  ------------------------------------------------------------
  -- to_hxstring

  function to_hxstring (A : std_ulogic_vector) return string is

  ------------------------------------------------------------

  begin

    return local_to_hxstring(A, IsSigned => FALSE);

  end function to_hxstring;

  ------------------------------------------------------------
  -- to_hxstring

  function to_hxstring (A : unsigned) return string is

  ------------------------------------------------------------

  begin

    return local_to_hxstring(std_ulogic_vector(A), IsSigned => FALSE);

  end function to_hxstring;

  ------------------------------------------------------------
  -- to_hxstring

  function to_hxstring (A : signed) return string is

  ------------------------------------------------------------

  begin

    return local_to_hxstring(std_ulogic_vector(A), IsSigned => TRUE);

  end function to_hxstring;

  ------------------------------------------------------------
  -- Justify
  --   w/ Fill Character
  --   w/o Fill character, Parameter order & names sensible
  ------------------------------------------------------------

  function Justify (
    S       : string;
    Fill    : character;
    Amount  : natural;
    Align   : AlignType := LEFT
  ) return string is

    constant FILL_LEN      : integer                := maximum(1, Amount - S'length);
    constant HALF_FILL_LEN : integer                := (FILL_LEN + 1) / 2;
    constant FILL_STRING   : string(1 to  FILL_LEN) := (others => FILL);

  begin

    if S'length >= Amount then
      return S;
    end if;

    case Align is

      when LEFT =>  return S & FILL_STRING;

      when RIGHT =>  return FILL_STRING & S;

      when CENTER =>  return FILL_STRING(1 to HALF_FILL_LEN) & S & FILL_STRING(HALF_FILL_LEN + 1 to FILL_LEN);

    end case;

  end function Justify;

  function Justify (
    S       : string;
    Amount  : natural;
    Align   : AlignType := LEFT
  ) return string is
  begin

    return Justify(S, ' ', Amount, Align);

  end function Justify;

  ------------------------------------------------------------
  -- FileExists
  --    Return TRUE if file exists
  ------------------------------------------------------------

  impure function FileExists (FileName : string) return boolean is

    file FileID : text;
    -- Check whether the file opens for reading without raising an exception.
    variable status : file_open_status;

  begin

    file_open(status, FileID, FileName, READ_MODE);
    file_close(FileID);
    return status = OPEN_OK;

  end function FileExists;

end package body TextUtilPkg;
