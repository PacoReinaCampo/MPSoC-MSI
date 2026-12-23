--
  --  File Name:         ScoreBoardPkg_slv_c.vhd
  --  Design Unit Name:  ScoreBoardPkg_slv
  --  Revision:          STANDARD VERSION
  --
  --  Maintainer:        Jim Lewis      email:  jim@synthworks.com
  --  Contributor(s):
  --     Jim Lewis          email:  jim@synthworks.com
  --
  --
  --  Description:
  --    Defines types and methods to implement a FIFO based Scoreboard
  --    Defines type ScoreBoardPType
  --    Defines methods for putting values the scoreboard
  --
  --  Developed for:
  --        SynthWorks Design Inc.
  --        VHDL Training Classes
  --        11898 SW 128th Ave.  Tigard, Or  97223
  --        http://www.SynthWorks.com
  --
  --  Revision History:
  --    Date      Version     Description
  --    01/2023   2023.01    OSVVM_OUTPUT_DIRECTORY replaced REPORTS_DIRECTORY
  --    09/2022   2022.09     Added FifoCount to YAML output.
  --    03/2022   2022.03     Removed deprecated SetAlertLogID in Singleton API
  --    02/2022   2022.02     Added WriteScoreboardYaml and GotScoreboards.  Updated NewID with ParentID,
  --                          ReportMode, Search, PrintParent.   Supports searching for Scoreboard models..
  --    01/2022   2022.01     Added CheckExpected.  Added SetCheckCountZero to ScoreboardPType
  --    08/2021   2021.08     Removed SetAlertLogID from singleton public interface - set instead by NewID
  --    06/2021   2021.06     Updated Data Structure, IDs for new use model, and Wrapper Subprograms
  --    10/2020   2020.10     Added Peek
  --    05/2020   2020.05     Updated calls to IncAffirmCount
  --                          Overloaded Check with functions that return pass/fail (T/F)
  --                          Added GetFifoCount.   Added GetPushCount which is same as GetItemCount
  --    01/2020   2020.01     Updated Licenses to Apache
  --    04/2018   2018.04     Made Pop Functions Visible.   Prep for AlertLogIDType being a type.
  --    05/2017   2017.05     First print Actual then only print Expected if mis-match
  --    11/2016   2016.11     Released as part of OSVVM
  --    06/2015   2015.06     Added Alerts, SetAlertLogID, Revised LocalPush, GetDropCount,
  --                          Deprecated SetFinish and ReportMode - REPORT_NONE, FileOpen
  --                          Deallocate, Initialized, Function SetName
  --    09/2013   2013.09     Added file handling, Check Count, Finish Status
  --                          Find, Flush
  --    08/2013   2013.08     Generics:  to_string replaced write, Match replaced check
  --                          Added Tags - Experimental
  --                          Added Array of Scoreboards
  --    08/2012   2012.08     Added Type and Subprogram Generics
  --    05/2012   2012.05     Changed FIFO to store pointers to ExpectedType
  --                          Allows usage of unconstrained arrays
  --    08/2010   2010.08     Added Tailpointer
  --    12/2006   2006.12     Initial revision
  --
  --
  --  This file is part of OSVVM.
  --
  --  Copyright (c) 2006 - 2023 by SynthWorks Design Inc.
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
  use work.OsvvmScriptSettingsPkg.all;
  use work.TranscriptPkg.all;
  use work.TextUtilPkg.all;
  use work.AlertLogPkg.all;
  use work.NamePkg.all;
  use work.NameStorePkg.all;
  use work.ResolutionPkg.all;

-- Expose FIFO scoreboards for logic vector transactions.
package ScoreBoardPkg_slv is

  --  generic (
  --    type ExpectedType ;
  --    type ActualType ;
  --    function Match(Actual : ActualType ;                           -- defaults
  --                   Expected : ExpectedType) return boolean ;       -- is "=" ;
  --    function expected_to_string(A : ExpectedType) return string ;  -- is to_string ;
  --    function actual_to_string  (A : ActualType) return string      -- is to_string ;
  --  ) ;

  --   --  For a VHDL-2002 package, comment out the generics and
  --   --  uncomment the following, it replaces a generic instance of the package.
  --   --  As a result, you will have multiple copies of the entire package.
  --   --  Inconvenient, but ok as it still works the same.

  subtype ExpectedType is std_ulogic_vector;

  subtype ActualType is std_ulogic_vector;

  alias Match              is work.AlertLogPkg.MetaMatch [std_ulogic_vector, std_ulogic_vector return boolean]; -- for std_logic_vector
  alias expected_to_string is to_hstring [std_logic_vector return string];                                      -- VHDL-2008
  alias actual_to_string   is to_hstring [std_logic_vector return string];                                      -- VHDL-2008

  -- ScoreboardReportType is deprecated
  -- Replaced by Affirmations.  ERROR is the default.  ALL turns on PASSED flag

  type ScoreboardReportType is (REPORT_ERROR, REPORT_ALL, REPORT_NONE); -- replaced by affirmations

  type ScoreboardIdType is record
    Id : integer_max;
  end record ScoreboardIdType;

  type ScoreboardIdArrayType is array (integer range <>) of ScoreboardIdType;

  type ScoreboardIdMatrixType is array (integer range <>, integer range <>) of ScoreboardIdType;

  -- Preparation for refactoring - if that ever happens.

  subtype FifoIdType is ScoreboardIdType;

  subtype FifoIdArrayType is ScoreboardIdArrayType;

  subtype FifoIdMatrixType is ScoreboardIdMatrixType;

  ------------------------------------------------------------
  -- Used by Scoreboard Store

  impure function NewID (
    Name          : String;
    ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
    ReportMode    : AlertLogReportModeType  := ENABLED;
    Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
    PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
  ) return ScoreboardIDType;

  ------------------------------------------------------------
  -- Vector: 1 to Size

  impure function NewID (
    Name          : String;
    Size          : positive;
    ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
    ReportMode    : AlertLogReportModeType  := ENABLED;
    Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
    PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
  ) return ScoreboardIDArrayType;

  ------------------------------------------------------------
  -- Vector: X(X'Left) to X(X'Right)

  impure function NewID (
    Name          : String;
    X             : integer_vector;
    ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
    ReportMode    : AlertLogReportModeType  := ENABLED;
    Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
    PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
  ) return ScoreboardIDArrayType;

  ------------------------------------------------------------
  -- Matrix: 1 to X, 1 to Y

  impure function NewID (
    Name          : String;
    X          : positive;
    Y          : positive;
    ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
    ReportMode    : AlertLogReportModeType  := ENABLED;
    Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
    PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
  ) return ScoreboardIdMatrixType;

  ------------------------------------------------------------
  -- Matrix: X(X'Left) to X(X'Right), Y(Y'Left) to Y(Y'Right)

  impure function NewID (
    Name          : String;
    X          : integer_vector;
    Y          : integer_vector;
    ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
    ReportMode    : AlertLogReportModeType  := ENABLED;
    Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
    PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
  ) return ScoreboardIdMatrixType;

  ------------------------------------------------------------
  -- Push items into the scoreboard/FIFO

  -- Simple Scoreboard, no tag

  procedure Push (
    constant ID   : in  ScoreboardIDType;
    constant Item : in  ExpectedType
  );

  -- Simple Tagged Scoreboard

  procedure Push (
    constant ID   : in  ScoreboardIDType;
    constant Tag  : in  string;
    constant Item : in  ExpectedType
  );

  ------------------------------------------------------------
  -- Check received item with item in the scoreboard/FIFO

  -- Simple Scoreboard, no tag

  procedure Check (
    constant ID         : in  ScoreboardIDType;
    constant ActualData : in ActualType
  );

  -- Simple Tagged Scoreboard

  procedure Check (
    constant ID         : in  ScoreboardIDType;
    constant Tag        : in  string;
    constant ActualData : in  ActualType
  );

  -- Simple Scoreboard, no tag

  impure function Check (
    constant ID           : in  ScoreboardIDType;
    constant ActualData   : in ActualType
  ) return boolean;

  -- Simple Tagged Scoreboard

  impure function Check (
    constant ID           : in  ScoreboardIDType;
    constant Tag          : in  string;
    constant ActualData   : in  ActualType
  ) return boolean;

  ----------------------------------------------
  -- Simple Scoreboard, no tag

  procedure CheckExpected (
    constant ID           : in  ScoreboardIDType;
    constant ExpectedData : in  ActualType
  );

  -- Simple Tagged Scoreboard

  procedure CheckExpected (
    constant ID           : in  ScoreboardIDType;
    constant Tag          : in  string;
    constant ExpectedData : in  ActualType
  );

  -- Simple Scoreboard, no tag

  impure function CheckExpected (
    constant ID           : in  ScoreboardIDType;
    constant ExpectedData : in  ActualType
  ) return boolean;

  -- Simple Tagged Scoreboard

  impure function CheckExpected (
    constant ID           : in  ScoreboardIDType;
    constant Tag          : in  string;
    constant ExpectedData : in  ActualType
  ) return boolean;

  ------------------------------------------------------------
  -- Pop the top item (FIFO) from the scoreboard/FIFO

  -- Simple Scoreboard, no tag

  procedure Pop (
    constant ID   : in  ScoreboardIDType;
    variable Item : out  ExpectedType
  );

  -- Simple Tagged Scoreboard

  procedure Pop (
    constant ID   : in  ScoreboardIDType;
    constant Tag  : in  string;
    variable Item : out  ExpectedType
  );

  ------------------------------------------------------------
  -- Pop the top item (FIFO) from the scoreboard/FIFO
  -- Caution:  this did not work in older simulators (@2013)

  -- Simple Scoreboard, no tag

  impure function Pop (
    constant ID     : in  ScoreboardIDType
  ) return ExpectedType;

  -- Simple Tagged Scoreboard

  impure function Pop (
    constant ID     : in  ScoreboardIDType;
    constant Tag    : in  string
  ) return ExpectedType;

  ------------------------------------------------------------
  -- Peek at the top item (FIFO) from the scoreboard/FIFO

  -- Simple Tagged Scoreboard

  procedure Peek (
    constant ID   : in  ScoreboardIDType;
    constant Tag  : in  string;
    variable Item : out ExpectedType
  );

  -- Simple Scoreboard, no tag

  procedure Peek (
    constant ID   : in  ScoreboardIDType;
    variable Item : out  ExpectedType
  );

  ------------------------------------------------------------
  -- Peek at the top item (FIFO) from the scoreboard/FIFO
  -- Caution:  this did not work in older simulators (@2013)

  -- Tagged Scoreboards

  impure function Peek (
    constant ID     : in  ScoreboardIDType;
    constant Tag    : in  string
  ) return ExpectedType;

  -- Simple Scoreboard

  impure function Peek (
    constant ID     : in  ScoreboardIDType
  ) return ExpectedType;

  ------------------------------------------------------------
  -- Empty - check to see if scoreboard is empty
  -- Simple

  impure function ScoreboardEmpty (
    constant ID     : in  ScoreboardIDType
  ) return boolean;
  -- Tagged

  impure function ScoreboardEmpty (
    constant ID     : in  ScoreboardIDType;
    constant Tag    : in  string
  ) return boolean; -- Simple, Tagged

  impure function Empty (
    constant ID     : in  ScoreboardIDType
  ) return boolean;
  -- Tagged

  impure function Empty (
    constant ID     : in  ScoreboardIDType;
    constant Tag    : in  string
  ) return boolean; -- Simple, Tagged

  --!!  ------------------------------------------------------------
  --!!  -- SetAlertLogID - associate an AlertLogID with a scoreboard to allow integrated error reporting
  --!!  procedure SetAlertLogID(
  --!!    constant ID              : in  ScoreboardIDType ;
  --!!    constant Name            : in  string ;
  --!!    constant ParentID        : in  AlertLogIDType := OSVVM_SCOREBOARD_ALERTLOG_ID ;
  --!!    constant CreateHierarchy : in  Boolean := TRUE ;
  --!!    constant DoNotReport     : in  Boolean := FALSE
  --!!  ) ;
  --!!
  --!!  -- Use when an AlertLogID is used by multiple items (Model or other Scoreboards).  See also AlertLogPkg.GetAlertLogID
  --!!  procedure SetAlertLogID (
  --!!    constant ID     : in  ScoreboardIDType ;
  --!!    constant A      : AlertLogIDType
  --!!  ) ;

  impure function GetAlertLogID (
    constant ID     : in  ScoreboardIDType
  ) return AlertLogIDType;

  ------------------------------------------------------------
  -- Scoreboard Introspection

  -- Number of items put into scoreboard

  impure function GetItemCount (
    constant ID     : in  ScoreboardIDType
  ) return integer; -- Simple, with or without tags

  impure function GetPushCount (
    constant ID     : in  ScoreboardIDType
  ) return integer; -- Simple, with or without tags

  -- Number of items removed from scoreboard by pop or check

  impure function GetPopCount (
    constant ID     : in  ScoreboardIDType
  ) return integer;

  -- Number of items currently in the scoreboard (= PushCount - PopCount - DropCount)

  impure function GetFifoCount (
    constant ID     : in  ScoreboardIDType
  ) return integer;

  -- Number of items checked by scoreboard

  impure function GetCheckCount (
    constant ID     : in  ScoreboardIDType
  ) return integer; -- Simple, with or without tags

  -- Number of items dropped by scoreboard.  See Find/Flush

  impure function GetDropCount (
    constant ID     : in  ScoreboardIDType
  ) return integer; -- Simple, with or without tags

  ------------------------------------------------------------
  -- Find - Returns the ItemNumber for a value and tag (if applicable) in a scoreboard.
  -- Find returns integer'left if no match found
  -- Also See Flush.  Flush will drop items up through the ItemNumber

  -- Simple Scoreboard

  impure function Find (
    constant ID          : in  ScoreboardIDType;
    constant ActualData  :  in  ActualType
  ) return integer;

  -- Tagged Scoreboard

  impure function Find (
    constant ID          : in  ScoreboardIDType;
    constant Tag         :  in  string;
    constant ActualData  :  in  ActualType
  ) return integer;

  ------------------------------------------------------------
  -- Flush - Remove elements in the scoreboard upto and including the one with ItemNumber
  -- See Find to identify an ItemNumber of a particular value and tag (if applicable)

  -- Simple Scoreboards

  procedure Flush (
    constant ID         : in  ScoreboardIDType;
    constant ItemNumber :  in  integer
  );

  -- Tagged Scoreboards - only removes items that also match the tag

  procedure Flush (
    constant ID         : in  ScoreboardIDType;
    constant Tag        :  in  string;
    constant ItemNumber :  in  integer
  );

  ------------------------------------------------------------
  -- Writing YAML Reports

  impure function GotScoreboards return boolean;

  procedure WriteScoreboardYaml (
    FileName : string         := "";
    OpenKind : File_Open_Kind := WRITE_MODE
  );

  ------------------------------------------------------------
  -- Generally these are not required.  When a simulation ends and
  -- another simulation is started, a simulator will release all allocated items.

  procedure Deallocate (
    constant ID : in  ScoreboardIDType
  ); -- Deletes all allocated items

  procedure Initialize (
    constant ID : in  ScoreboardIDType
  ); -- Creates initial data structure if it was destroyed with Deallocate

  ------------------------------------------------------------
  -- Get error count
  -- Deprecated, replaced by usage of Alerts
  -- AlertFLow:      Instead use AlertLogPkg.ReportAlerts or AlertLogPkg.GetAlertCount
  -- Not AlertFlow:  use GetErrorCount to get total error count

  -- Scoreboards, with or without tag

  impure function GetErrorCount (
    constant ID     : in  ScoreboardIDType
  ) return integer;

  ------------------------------------------------------------

  procedure CheckFinish (
    ------------------------------------------------------------
    ID               : ScoreboardIDType;
    FinishCheckCount : integer;
    FinishEmpty      : boolean
  );

  ------------------------------------------------------------
  -- SetReportMode
  -- Not AlertFlow
  --     REPORT_ALL:     Replaced by AlertLogPkg.SetLogEnable(PASSED, TRUE)
  --     REPORT_ERROR:   Replaced by AlertLogPkg.SetLogEnable(PASSED, FALSE)
  --     REPORT_NONE:    Deprecated, do not use.
  -- AlertFlow:
  --     REPORT_ALL:     Replaced by AlertLogPkg.SetLogEnable(AlertLogID, PASSED, TRUE)
  --     REPORT_ERROR:   Replaced by AlertLogPkg.SetLogEnable(AlertLogID, PASSED, FALSE)
  --     REPORT_NONE:    Replaced by AlertLogPkg.SetAlertEnable(AlertLogID, ERROR, FALSE)

  procedure SetReportMode (
    constant ID           : in  ScoreboardIDType;
    constant ReportModeIn : in  ScoreboardReportType
  );

  impure function GetReportMode (
    constant ID           : in  ScoreboardIDType
  ) return ScoreboardReportType;

  type ScoreBoardPType is protected

    ------------------------------------------------------------
    -- Used by Scoreboard Store

    impure function NewID (
      Name          : String;
      ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
      ReportMode    : AlertLogReportModeType  := ENABLED;
      Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
      PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
    ) return ScoreboardIDType;

    ------------------------------------------------------------
    -- Vector: 1 to Size

    impure function NewID (
      Name          : String;
      Size          : positive;
      ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
      ReportMode    : AlertLogReportModeType  := ENABLED;
      Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
      PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
    ) return ScoreboardIDArrayType;

    ------------------------------------------------------------
    -- Vector: X(X'Left) to X(X'Right)

    impure function NewID (
      Name          : String;
      X             : integer_vector;
      ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
      ReportMode    : AlertLogReportModeType  := ENABLED;
      Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
      PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
    ) return ScoreboardIDArrayType;

    ------------------------------------------------------------
    -- Matrix: 1 to X, 1 to Y

    impure function NewID (
      Name          : String;
      X          : positive;
      Y          : positive;
      ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
      ReportMode    : AlertLogReportModeType  := ENABLED;
      Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
      PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
    ) return ScoreboardIdMatrixType;

    ------------------------------------------------------------
    -- Matrix: X(X'Left) to X(X'Right), Y(Y'Left) to Y(Y'Right)

    impure function NewID (
      Name          : String;
      X          : integer_vector;
      Y          : integer_vector;
      ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
      ReportMode    : AlertLogReportModeType  := ENABLED;
      Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
      PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
    ) return ScoreboardIdMatrixType;

    ------------------------------------------------------------
    -- Emulate arrays of scoreboards

    procedure SetArrayIndex (
      L : integer;
      R : integer
    ); -- supports integer indices

    procedure SetArrayIndex (R : natural); -- indicies 1 to R

    impure function GetArrayIndex return integer_vector;

    impure function GetArrayLength return natural;

    ------------------------------------------------------------
    -- Push items into the scoreboard/FIFO

    -- Simple Scoreboard, no tag

    procedure Push (Item   : in  ExpectedType);

    -- Simple Tagged Scoreboard

    procedure Push (
      constant Tag  : in  string;
      constant Item : in  ExpectedType
    );

    -- Array of Scoreboards, no tag

    procedure Push (
      constant Index : in  integer;
      constant Item  : in  ExpectedType
    );

    -- Array of Tagged Scoreboards

    procedure Push (
      constant Index : in  integer;
      constant Tag   : in  string;
      constant Item  : in  ExpectedType
    );

    --    ------------------------------------------------------------
    --    -- Push items into the scoreboard/FIFO
    --    -- Function form supports chaining of operations
    --    -- In 2013, this caused overloading issues in some simulators, will retest later
    --
    --      -- Simple Scoreboard, no tag
    --      impure function Push (Item : ExpectedType) return ExpectedType ;
    --
    --      -- Simple Tagged Scoreboard
    --      impure function Push (
    --        constant Tag    : in  string ;
    --        constant Item   : in  ExpectedType
    --      ) return ExpectedType ;
    --
    --      -- Array of Scoreboards, no tag
    --      impure function Push (
    --        constant Index  : in  integer ;
    --        constant Item   : in  ExpectedType
    --      ) return ExpectedType ;
    --
    --      -- Array of Tagged Scoreboards
    --      impure function Push (
    --        constant Index  : in  integer ;
    --        constant Tag    : in  string ;
    --        constant Item   : in  ExpectedType
    --      ) return ExpectedType ; -- for chaining of operations

    ------------------------------------------------------------
    -- Check received item with item in the scoreboard/FIFO

    -- Simple Scoreboard, no tag

    procedure Check (ActualData : ActualType);

    -- Simple Tagged Scoreboard

    procedure Check (
      constant Tag        : in  string;
      constant ActualData : in  ActualType
    );

    -- Array of Scoreboards, no tag

    procedure Check (
      constant Index      : in  integer;
      constant ActualData : in ActualType
    );

    -- Array of Tagged Scoreboards

    procedure Check (
      constant Index      : in  integer;
      constant Tag        : in  string;
      constant ActualData : in  ActualType
    );

    -- Simple Scoreboard, no tag

    impure function Check (ActualData : ActualType) return boolean;

    -- Simple Tagged Scoreboard

    impure function Check (
      constant Tag          : in  string;
      constant ActualData   : in  ActualType
    ) return boolean;

    -- Array of Scoreboards, no tag

    impure function Check (
      constant Index        : in  integer;
      constant ActualData   : in ActualType
    ) return boolean;

    -- Array of Tagged Scoreboards

    impure function Check (
      constant Index        : in  integer;
      constant Tag          : in  string;
      constant ActualData   : in  ActualType
    ) return boolean;

    -------------------------------
    -- Array of Tagged Scoreboards

    impure function CheckExpected (
      constant Index        : in  integer;
      constant Tag          : in  string;
      constant ExpectedData : in  ActualType
    ) return boolean;

    ------------------------------------------------------------
    -- Pop the top item (FIFO) from the scoreboard/FIFO

    -- Simple Scoreboard, no tag

    procedure Pop (variable Item : out  ExpectedType);

    -- Simple Tagged Scoreboard

    procedure Pop (
      constant Tag  : in  string;
      variable Item : out  ExpectedType
    );

    -- Array of Scoreboards, no tag

    procedure Pop (
      constant Index : in   integer;
      variable Item  : out  ExpectedType
    );

    -- Array of Tagged Scoreboards

    procedure Pop (
      constant Index : in  integer;
      constant Tag   : in  string;
      variable Item  : out  ExpectedType
    );

    ------------------------------------------------------------
    -- Pop the top item (FIFO) from the scoreboard/FIFO
    -- Caution:  this did not work in older simulators (@2013)

    -- Simple Scoreboard, no tag

    impure function Pop return ExpectedType;

    -- Simple Tagged Scoreboard

    impure function Pop (
      constant Tag : in  string
    ) return ExpectedType;

    -- Array of Scoreboards, no tag

    impure function Pop (Index : integer) return ExpectedType;

    -- Array of Tagged Scoreboards

    impure function Pop (
      constant Index  : in  integer;
      constant Tag    : in  string
    ) return ExpectedType;

    ------------------------------------------------------------
    -- Peek at the top item (FIFO) from the scoreboard/FIFO

    -- Array of Tagged Scoreboards

    procedure Peek (
      constant Index : in  integer;
      constant Tag   : in  string;
      variable Item  : out ExpectedType
    );

    -- Array of Scoreboards, no tag

    procedure Peek (
      constant Index : in  integer;
      variable Item  : out  ExpectedType
    );

    -- Simple Tagged Scoreboard

    procedure Peek (
      constant Tag  : in  string;
      variable Item : out  ExpectedType
    );

    -- Simple Scoreboard, no tag

    procedure Peek (variable Item : out  ExpectedType);

    ------------------------------------------------------------
    -- Peek at the top item (FIFO) from the scoreboard/FIFO
    -- Caution:  this did not work in older simulators (@2013)

    -- Array of Tagged Scoreboards

    impure function Peek (
      constant Index  : in  integer;
      constant Tag    : in  string
    ) return ExpectedType;

    -- Array of Scoreboards, no tag

    impure function Peek (Index : integer) return ExpectedType;

    -- Simple Tagged Scoreboard

    impure function Peek (
      constant Tag : in  string
    ) return ExpectedType;

    -- Simple Scoreboard, no tag

    impure function Peek return ExpectedType;

    ------------------------------------------------------------
    -- Empty - check to see if scoreboard is empty

    impure function Empty return boolean; -- Simple

    impure function Empty (Tag : String) return boolean; -- Simple, Tagged

    impure function Empty (Index  : integer) return boolean; -- Array

    impure function Empty (
      Index  : integer;
      Tag : String
    ) return boolean; -- Array, Tagged

    ------------------------------------------------------------
    -- SetAlertLogID - associate an AlertLogID with a scoreboard to allow integrated error reporting
    -- ReportMode := ENABLED when not DoNotReport else DISABLED ;

    procedure SetAlertLogID (
      Index           : Integer;
      Name            : string;
      ParentID        : AlertLogIDType := OSVVM_SCOREBOARD_ALERTLOG_ID;
      CreateHierarchy : Boolean        := TRUE;
      DoNotReport     : Boolean        := FALSE
    );

    procedure SetAlertLogID (
      Name            : string;
      ParentID        : AlertLogIDType := OSVVM_SCOREBOARD_ALERTLOG_ID;
      CreateHierarchy : Boolean        := TRUE;
      DoNotReport     : Boolean        := FALSE
    );
    -- Use when an AlertLogID is used by multiple items (Model or other Scoreboards).  See also AlertLogPkg.GetAlertLogID

    procedure SetAlertLogID (
      Index : Integer;
      A     : AlertLogIDType
    );

    procedure SetAlertLogID (A : AlertLogIDType);

    impure function GetAlertLogID (Index : Integer) return AlertLogIDType;

    impure function GetAlertLogID return AlertLogIDType;

    ------------------------------------------------------------
    -- Set a scoreboard name.
    -- Used when scoreboard AlertLogID is shared between different sources.

    procedure SetName (Name : String);

    impure function SetName (Name : String) return string;

    impure function GetName (DefaultName : string := "Scoreboard") return string;

    ------------------------------------------------------------
    -- Scoreboard Introspection

    -- Number of items put into scoreboard

    impure function GetItemCount return integer; -- Simple, with or without tags

    impure function GetItemCount (Index  : integer) return integer; -- Arrays, with or without tags

    impure function GetPushCount return integer; -- Simple, with or without tags

    impure function GetPushCount (Index  : integer) return integer; -- Arrays, with or without tags

    -- Number of items removed from scoreboard by pop or check

    impure function GetPopCount (Index  : integer) return integer;

    impure function GetPopCount return integer;

    -- Number of items currently in the scoreboard (= PushCount - PopCount - DropCount)

    impure function GetFifoCount (Index  : integer) return integer;

    impure function GetFifoCount return integer;

    -- Number of items checked by scoreboard

    impure function GetCheckCount return integer; -- Simple, with or without tags

    impure function GetCheckCount (Index  : integer) return integer; -- Arrays, with or without tags

    -- Number of items dropped by scoreboard.  See Find/Flush

    impure function GetDropCount return integer; -- Simple, with or without tags

    impure function GetDropCount (Index  : integer) return integer; -- Arrays, with or without tags

    ------------------------------------------------------------
    -- Find - Returns the ItemNumber for a value and tag (if applicable) in a scoreboard.
    -- Find returns integer'left if no match found
    -- Also See Flush.  Flush will drop items up through the ItemNumber

    -- Simple Scoreboard

    impure function Find (
      constant ActualData  :  in  ActualType
    ) return integer;

    -- Tagged Scoreboard

    impure function Find (
      constant Tag         :  in  string;
      constant ActualData  :  in  ActualType
    ) return integer;

    -- Array of Simple Scoreboards

    impure function Find (
      constant Index       :  in  integer;
      constant ActualData  :  in  ActualType
    ) return integer;

    -- Array of Tagged Scoreboards

    impure function Find (
      constant Index       :  in  integer;
      constant Tag         :  in  string;
      constant ActualData  :  in  ActualType
    ) return integer;

    ------------------------------------------------------------
    -- Flush - Remove elements in the scoreboard upto and including the one with ItemNumber
    -- See Find to identify an ItemNumber of a particular value and tag (if applicable)

    -- Simple Scoreboard

    procedure Flush (
      constant ItemNumber :  in  integer
    );

    -- Tagged Scoreboard - only removes items that also match the tag

    procedure Flush (
      constant Tag        :  in  string;
      constant ItemNumber :  in  integer
    );

    -- Array of Simple Scoreboards

    procedure Flush (
      constant Index      :  in  integer;
      constant ItemNumber :  in  integer
    );

    -- Array of Tagged Scoreboards - only removes items that also match the tag

    procedure Flush (
      constant Index      :  in  integer;
      constant Tag        :  in  string;
      constant ItemNumber :  in  integer
    );

    ------------------------------------------------------------
    -- Writing YAML Reports

    impure function GotScoreboards return boolean;

    procedure WriteScoreboardYaml (
      FileName : string         := "";
      OpenKind : File_Open_Kind := WRITE_MODE
    );

    ------------------------------------------------------------
    -- Generally these are not required.  When a simulation ends and
    -- another simulation is started, a simulator will release all allocated items.

    procedure Deallocate; -- Deletes all allocated items

    procedure Initialize; -- Creates initial data structure if it was destroyed with Deallocate

    ------------------------------------------------------------
    ------------------------------------------------------------
    -- Deprecated.  Use alerts directly instead.
    -- AlertIF(SB.GetCheckCount < 10, ....) ;
    -- AlertIf(Not SB.Empty, ...) ;
    ------------------------------------------------------------
    -- Set alerts if scoreboard not empty or if CheckCount <
    -- Use if need to check empty or CheckCount for a specific scoreboard.

    -- Simple Scoreboards, with or without tag

    procedure CheckFinish (
      FinishCheckCount : integer;
      FinishEmpty      : boolean
    );

    -- Array of Scoreboards, with or without tag

    procedure CheckFinish (
      Index            : integer;
      FinishCheckCount : integer;
      FinishEmpty      : boolean
    );

    ------------------------------------------------------------
    -- Get error count
    -- Deprecated, replaced by usage of Alerts
    -- AlertFLow:      Instead use AlertLogPkg.ReportAlerts or AlertLogPkg.GetAlertCount
    -- Not AlertFlow:  use GetErrorCount to get total error count

    -- Simple Scoreboards, with or without tag

    impure function GetErrorCount return integer;

    -- Array of Scoreboards, with or without tag

    impure function GetErrorCount (Index : integer) return integer;

    ------------------------------------------------------------
    -- Error count manipulation

    -- IncErrorCount - not recommended, use alerts instead - may be deprecated in the future

    procedure IncErrorCount; -- Simple, with or without tags

    procedure IncErrorCount (Index  : integer); -- Arrays, with or without tags

    -- Clear error counter.  Caution does not change AlertCounts, must also use AlertLogPkg.ClearAlerts

    procedure SetErrorCountZero; -- Simple, with or without tags

    procedure SetErrorCountZero (Index  : integer); -- Arrays, with or without tags
    -- Clear check counter. Caution does not change AffirmationCounters

    procedure SetCheckCountZero; -- Simple, with or without tags

    procedure SetCheckCountZero (Index  : integer); -- Arrays, with or without tags

    ------------------------------------------------------------
    ------------------------------------------------------------
    -- Deprecated.  Names changed.  Maintained for backward compatibility  - would prefer an alias
    ------------------------------------------------------------

    procedure FileOpen (
      FileName : string;
      OpenKind : File_Open_Kind
    ); -- Replaced by TranscriptPkg.TranscriptOpen

    procedure PutExpectedData (ExpectedData : ExpectedType); -- Replaced by push

    procedure CheckActualData (ActualData : ActualType); -- Replaced by Check

    impure function GetItemNumber return integer; -- Replaced by GetItemCount

    procedure SetMessage (MessageIn : String); -- Replaced by SetName

    impure function GetMessage return string; -- Replaced by GetName

    -- Deprecated and may be deleted in a future revision

    procedure SetFinish ( -- Replaced by CheckFinish
      Index       : integer;
      FCheckCount : integer;
      FEmpty      : boolean := TRUE;
      FStatus     : boolean := TRUE
    );

    procedure SetFinish ( -- Replaced by CheckFinish
      FCheckCount : integer;
      FEmpty      : boolean := TRUE;
      FStatus     : boolean := TRUE
    );

    ------------------------------------------------------------
    -- SetReportMode
    -- Not AlertFlow
    --     REPORT_ALL:     Replaced by AlertLogPkg.SetLogEnable(PASSED, TRUE)
    --     REPORT_ERROR:   Replaced by AlertLogPkg.SetLogEnable(PASSED, FALSE)
    --     REPORT_NONE:    Deprecated, do not use.
    -- AlertFlow:
    --     REPORT_ALL:     Replaced by AlertLogPkg.SetLogEnable(AlertLogID, PASSED, TRUE)
    --     REPORT_ERROR:   Replaced by AlertLogPkg.SetLogEnable(AlertLogID, PASSED, FALSE)
    --     REPORT_NONE:    Replaced by AlertLogPkg.SetAlertEnable(AlertLogID, ERROR, FALSE)

    procedure SetReportMode (ReportModeIn : ScoreboardReportType);

    impure function GetReportMode return ScoreboardReportType;

  ------------------------------------------------------------
  ------------------------------------------------------------
  --    -- Deprecated Interface to NewID
  --    impure function NewID (Name : String; ParentAlertLogID : AlertLogIDType; DoNotReport : Boolean) return ScoreboardIDType ;
  --    -- Vector: 1 to Size
  --    impure function NewID (Name : String; Size : positive; ParentAlertLogID : AlertLogIDType; DoNotReport : Boolean) return ScoreboardIDArrayType ;
  --    -- Vector: X(X'Left) to X(X'Right)
  --    impure function NewID (Name : String; X : integer_vector; ParentAlertLogID : AlertLogIDType; DoNotReport : Boolean) return ScoreboardIDArrayType ;
  --    -- Matrix: 1 to X, 1 to Y
  --    impure function NewID (Name : String; X, Y : positive; ParentAlertLogID : AlertLogIDType; DoNotReport : Boolean) return ScoreboardIdMatrixType ;
  --    -- Matrix: X(X'Left) to X(X'Right), Y(Y'Left) to Y(Y'Right)
  --    impure function NewID (Name : String; X, Y : integer_vector; ParentAlertLogID : AlertLogIDType; DoNotReport : Boolean) return ScoreboardIdMatrixType ;

  end protected ScoreBoardPType;

  ------------------------------------------------------------
  -- Deprecated Interface to NewID

  impure function NewID (
    Name : String;
    ParentAlertLogID : AlertLogIDType;
    DoNotReport : Boolean
  ) return ScoreboardIDType;
  -- Vector: 1 to Size

  impure function NewID (
    Name : String;
    Size : positive;
    ParentAlertLogID : AlertLogIDType;
    DoNotReport : Boolean
  ) return ScoreboardIDArrayType;
  -- Vector: X(X'Left) to X(X'Right)

  impure function NewID (
    Name : String;
    X : integer_vector;
    ParentAlertLogID : AlertLogIDType;
    DoNotReport : Boolean
  ) return ScoreboardIDArrayType;
  -- Matrix: 1 to X, 1 to Y

  impure function NewID (
    Name : String;
    X : positive;
    Y : positive;
    ParentAlertLogID : AlertLogIDType;
    DoNotReport : Boolean
  ) return ScoreboardIdMatrixType;
  -- Matrix: X(X'Left) to X(X'Right), Y(Y'Left) to Y(Y'Right)

  impure function NewID (
    Name : String;
    X : integer_vector;
    Y : integer_vector;
    ParentAlertLogID : AlertLogIDType;
    DoNotReport : Boolean
  ) return ScoreboardIdMatrixType;

end ScoreBoardPkg_slv;

-- ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
-- ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
-- Maintain expected logic vectors and report mismatches.

package body ScoreBoardPkg_slv is

  type ScoreBoardPType is protected body

    type ExpectedPointerType is access ExpectedType;

    type ListType;

    type ListPointerType is access ListType;

    type ListType is record
      ItemNumber  : integer;
      TagPtr      : line;
      ExpectedPtr : ExpectedPointerType;
      NextPtr     : ListPointerType;
    end record;

    --!! Replace the following with
    --    type ScoreboardRecType is record
    --      HeadPointer    : ListPointerType ;
    --      TailPointer    : ListPointerType ;
    --      PopListPointer : ListPointerType ;
    --
    --      ErrCnt         : integer ;
    --      DropCount      : integer ;
    --      ItemNumber     : integer ;
    --      PopCount       : integer ;
    --      CheckCount     : integer ;
    --      AlertLogID     : AlertLogIDType ;
    --      Name           : NameStoreIDType ;
    --      ReportMode     : ScoreboardReportType ;
    --    end record ScoreboardRecType ;
    --
    --    type ScoreboardRecArrayType is array (integer range <>) of ScoreboardRecType ;
    --    type ScoreboardRecArrayPointerType is access ScoreboardRecArrayType ;
    --    variable ScoreboardPointer : ScoreboardRecArrayPointerType ;
    --
    --    -- Alas unfortunately aliases don't word as follows:
    --    -- alias HeadPointer(I) is ScoreboardPointer(I).HeadPointer ;

    type ListArrayType is array (integer range <>) of ListPointerType;

    type ListArrayPointerType is access ListArrayType;

    variable array_length_var : integer := 1;

    -- Original Code
    --    variable HeadPointer     : ListArrayPointerType := new ListArrayType(1 to 1) ;
    --    variable TailPointer     : ListArrayPointerType := new ListArrayType(1 to 1)  ;
    --    -- PopListPointer needed for Pop to be a function - alternately need 2019 features
    --    variable PopListPointer  : ListArrayPointerType := new ListArrayType(1 to 1) ;
    --
    -- Legal, but crashes simulator more thoroughly
    --    variable HeadPointer     : ListArrayPointerType := new ListArrayType'(1 => NULL) ;
    --    variable TailPointer     : ListArrayPointerType := new ListArrayType'(1 => NULL) ;
    --    -- PopListPointer needed for Pop to be a function - alternately need 2019 features
    --    variable PopListPointer  : ListArrayPointerType := new ListArrayType'(1 => NULL) ;
    -- Working work around for QS 2020.04 and 2021.02
    variable template : ListArrayType(1 to 1);  -- Work around for QS 2020.04 and 2021.02

    variable head_pointer : ListArrayPointerType := new ListArrayType'(template);
    variable tail_pointer : ListArrayPointerType := new ListArrayType'(template);
    -- PopListPointer needed for Pop to be a function - alternately need 2019 features
    variable pop_list_pointer : ListArrayPointerType := new ListArrayType'(template);

    type IntegerArrayType is array (integer range <>) of Integer;

    type IntegerArrayPointerType is access IntegerArrayType;

    type AlertLogIDArrayType is array (integer range <>) of AlertLogIDType;

    type AlertLogIDArrayPointerType is access AlertLogIDArrayType;

    variable err_cnt_var      : IntegerArrayPointerType    := new IntegerArrayType'(1 => 0);
    variable drop_count_var   : IntegerArrayPointerType    := new IntegerArrayType'(1 => 0);
    variable item_number_var  : IntegerArrayPointerType    := new IntegerArrayType'(1 => 0);
    variable pop_count_var    : IntegerArrayPointerType    := new IntegerArrayType'(1 => 0);
    variable check_count_var  : IntegerArrayPointerType    := new IntegerArrayType'(1 => 0);
    variable alert_log_id_var : AlertLogIDArrayPointerType := new AlertLogIDArrayType'(1 => OSVVM_SCOREBOARD_ALERTLOG_ID);

    variable name_var        : NamePType;
    variable report_mode_var : ScoreboardReportType;
    variable first_index_var : integer := 1;

    variable print_index_var : boolean := TRUE;

    variable called_new_id    : boolean := FALSE;
    variable local_name_store : NameStorePType;

    ------------------------------------------------------------
    -- Used by ScoreboardStore
    variable num_items     : integer := 0;
    constant MIN_NUM_ITEMS : integer := 4; -- Temporarily small for testing

    --    constant MIN_NUM_ITEMS      : integer := 32 ; -- Min amount to resize array

    ------------------------------------------------------------

    procedure SetPrintIndex (Enable : boolean := TRUE) is

    ------------------------------------------------------------

    begin

      print_index_var := Enable;

    end procedure SetPrintIndex;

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
      variable NumItems    : inout integer;
      constant GrowAmount  : in integer;
      constant MinNumItems : in integer
    ) is

      variable new_num_items : integer;

    begin

      new_num_items := NumItems + GrowAmount;

      if new_num_items > head_pointer'length then
        SetArrayIndex(1, NormalizeArraySize(new_num_items, MinNumItems));
      end if;

      NumItems := new_num_items;

    end procedure GrowNumberItems;

    ------------------------------------------------------------
    -- Local/Private to package

    impure function LocalNewID (
      Name          : String;
      ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
      ReportMode    : AlertLogReportModeType  := ENABLED;
      Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
      PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
    ) return ScoreboardIDType is

      ------------------------------------------------------------
      variable name_id              : integer;

    begin

      name_id := local_name_store.find(Name, ParentID, Search);

      -- Share the scoreboards if they match
      if name_id /= ID_NOT_FOUND.ID then
        return ScoreboardIDType'(ID => name_id);
      else
        -- Resize Data Structure as necessary
        GrowNumberItems(num_items, GrowAmount => 1, MinNumItems => MIN_NUM_ITEMS);
        -- Create AlertLogID
        alert_log_id_var(num_items) := NewID(Name, ParentID, ReportMode, PrintParent, CreateHierarchy => FALSE);
        -- Add item to NameStore
        name_id := local_name_store.NewID(Name, ParentID, Search);
        AlertIfNotEqual(alert_log_id_var(num_items), name_id, num_items, "ScoreboardPkg: Index of LocalNameStore /= ScoreboardID");
        return ScoreboardIDType'(ID => num_items);
      end if;

    end function LocalNewID;

    ------------------------------------------------------------
    -- Used by Scoreboard Store

    impure function NewID (
      Name          : String;
      ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
      ReportMode    : AlertLogReportModeType  := ENABLED;
      Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
      PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
    ) return ScoreboardIDType is

      ------------------------------------------------------------
      variable resolved_search      : NameSearchType;
      variable resolved_print_parent : AlertLogPrintParentType;

    begin

      called_new_id := TRUE;
      SetPrintIndex(FALSE);  -- historic, but needed

      resolved_search       := ResolveSearch     (ParentID /= OSVVM_SCOREBOARD_ALERTLOG_ID, Search);
      resolved_print_parent := ResolvePrintParent(ParentID /= OSVVM_SCOREBOARD_ALERTLOG_ID, PrintParent);

      return LocalNewID(Name, ParentID, ReportMode, resolved_search, resolved_print_parent);

    end function NewID;

    ------------------------------------------------------------
    -- Vector. Assumes valid range (done by NewID)

    impure function LocalNewID (
      Name          : String;
      X             : integer_vector;
      ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
      ReportMode    : AlertLogReportModeType  := ENABLED;
      Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
      PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
    ) return ScoreboardIDArrayType is

      ------------------------------------------------------------
      variable result          : ScoreboardIDArrayType(X(X'left) to X(X'right));
      variable resolved_search  : NameSearchType;
      variable resolved_print_parent : AlertLogPrintParentType;
    --      variable ArrayParentID       : AlertLogIDType ;

    begin

      called_new_id := TRUE;
      SetPrintIndex(FALSE);  -- historic, but needed

      resolved_search       := ResolveSearch     (ParentID /= OSVVM_SCOREBOARD_ALERTLOG_ID, Search);
      resolved_print_parent := ResolvePrintParent(ParentID /= OSVVM_SCOREBOARD_ALERTLOG_ID, PrintParent);
      --      ArrayParentID       := NewID(Name, ParentID, ReportMode, ResolvedPrintParent, CreateHierarchy => FALSE) ;

      for i in result'range loop

        result(i) := LocalNewID(Name & "(" & to_string(i) & ")", ParentID, ReportMode, resolved_search, resolved_print_parent);

      end loop;

      return result;

    end function LocalNewID;

    ------------------------------------------------------------
    -- Vector: 1 to Size

    impure function NewID (
      Name          : String;
      Size          : positive;
      ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
      ReportMode    : AlertLogReportModeType  := ENABLED;
      Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
      PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
    ) return ScoreboardIDArrayType is

    ------------------------------------------------------------

    begin

      return LocalNewID(Name, (1, Size), ParentID, ReportMode, Search, PrintParent);

    end function NewID;

    ------------------------------------------------------------
    -- Vector: X(X'Left) to X(X'Right)

    impure function NewID (
      Name          : String;
      X             : integer_vector;
      ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
      ReportMode    : AlertLogReportModeType  := ENABLED;
      Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
      PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
    ) return ScoreboardIDArrayType is

    ------------------------------------------------------------

    begin

      AlertIf(ParentID, X'length /= 2, "ScoreboardPkg.NewID Array parameter X has " & to_string(X'length) & "dimensions.  Required to be 2", FAILURE);
      AlertIf(ParentID, X(X'Left) > X(X'right), "ScoreboardPkg.NewID Array parameter X(X'left): " & to_string(X'Left) & " must be <= X(X'right): " & to_string(X(X'right)), FAILURE);
      return LocalNewID(Name, X, ParentID, ReportMode, Search, PrintParent);

    end function NewID;

    ------------------------------------------------------------
    -- Matrix. Assumes valid indices (done by NewID)

    impure function LocalNewID (
      Name          : String;
      X          : integer_vector;
      Y          : integer_vector;
      ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
      ReportMode    : AlertLogReportModeType  := ENABLED;
      Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
      PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
    ) return ScoreboardIdMatrixType is

      ------------------------------------------------------------
      variable result          : ScoreboardIdMatrixType(X(X'left) to X(X'right), Y(Y'left) to Y(Y'right));
      variable resolved_search  : NameSearchType;
      variable resolved_print_parent : AlertLogPrintParentType;
    --      variable ArrayParentID       : AlertLogIDType ;

    begin

      called_new_id := TRUE;
      SetPrintIndex(FALSE);

      resolved_search       := ResolveSearch     (ParentID /= OSVVM_SCOREBOARD_ALERTLOG_ID, Search);
      resolved_print_parent := ResolvePrintParent(ParentID /= OSVVM_SCOREBOARD_ALERTLOG_ID, PrintParent);
      --      ArrayParentID       := NewID(Name, ParentID, ReportMode, ResolvedPrintParent, CreateHierarchy => FALSE) ;

      for i in X(X'left) to X(X'right) loop

        for j in Y(Y'left) to Y(Y'right) loop

          result(i, j) := LocalNewID(Name & "(" & to_string(i) & ", " & to_string(j) & ")", ParentID, ReportMode, resolved_search, resolved_print_parent);

        end loop;

      end loop;

      return result;

    end function LocalNewID;

    ------------------------------------------------------------
    -- Matrix: 1 to X, 1 to Y

    impure function NewID (
      Name          : String;
      X          : positive;
      Y          : positive;
      ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
      ReportMode    : AlertLogReportModeType  := ENABLED;
      Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
      PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
    ) return ScoreboardIdMatrixType is

    ------------------------------------------------------------

    begin

      return LocalNewID(Name, (1, X), (1, Y), ParentID, ReportMode, Search, PrintParent);

    end function NewID;

    ------------------------------------------------------------
    -- Matrix: X(X'Left) to X(X'Right), Y(Y'Left) to Y(Y'Right)

    impure function NewID (
      Name          : String;
      X          : integer_vector;
      Y          : integer_vector;
      ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
      ReportMode    : AlertLogReportModeType  := ENABLED;
      Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
      PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
    ) return ScoreboardIdMatrixType is

    ------------------------------------------------------------

    begin

      AlertIf(ParentID, X'length /= 2, "ScoreboardPkg.NewID Matrix parameter X has " & to_string(X'length) & "dimensions.  Required to be 2", FAILURE);
      AlertIf(ParentID, Y'length /= 2, "ScoreboardPkg.NewID Matrix parameter Y has " & to_string(Y'length) & "dimensions.  Required to be 2", FAILURE);
      AlertIf(ParentID, X(X'Left) > X(X'right), "ScoreboardPkg.NewID Matrix parameter X(X'left): " & to_string(X'Left) & " must be <= X(X'right): " & to_string(X(X'right)), FAILURE);
      AlertIf(ParentID, Y(Y'Left) > Y(Y'right), "ScoreboardPkg.NewID Matrix parameter Y(Y'left): " & to_string(Y'Left) & " must be <= Y(Y'right): " & to_string(Y(Y'right)), FAILURE);
      return LocalNewID(Name, X, Y, ParentID, ReportMode, Search, PrintParent);

    end function NewID;

    ------------------------------------------------------------

    procedure SetName (Name : String) is

    ------------------------------------------------------------

    begin

      name_var.Set(Name);

    end procedure SetName;

    ------------------------------------------------------------

    impure function SetName (Name : String) return string is

    ------------------------------------------------------------

    begin

      name_var.Set(Name);
      return Name;

    end function SetName;

    ------------------------------------------------------------

    impure function GetName (DefaultName : string := "Scoreboard") return string is

    ------------------------------------------------------------

    begin

      return name_var.Get(DefaultName);

    end function GetName;

    ------------------------------------------------------------

    procedure SetReportMode (ReportModeIn : ScoreboardReportType) is

    ------------------------------------------------------------

    begin

      report_mode_var := ReportModeIn;

      if report_mode_var = REPORT_ALL then
        Alert(OSVVM_SCOREBOARD_ALERTLOG_ID, "ScoreboardGenericPkg.SetReportMode: To turn off REPORT_ALL, use osvvm.AlertLogPkg.SetLogEnable(PASSED, FALSE)", WARNING);

        for i in alert_log_id_var'range loop

          SetLogEnable(alert_log_id_var(i), PASSED, TRUE);

        end loop;

      end if;

      if report_mode_var = REPORT_NONE then
        Alert(OSVVM_SCOREBOARD_ALERTLOG_ID, "ScoreboardGenericPkg.SetReportMode: ReportMode REPORT_NONE has been deprecated and will be removed in next revision.  Please contact OSVVM architect Jim Lewis if you need this capability.", WARNING);
      end if;

    end procedure SetReportMode;

    ------------------------------------------------------------

    impure function GetReportMode return ScoreboardReportType is

    ------------------------------------------------------------

    begin

      return report_mode_var;

    end function GetReportMode;

    ------------------------------------------------------------

    procedure SetArrayIndex (
      L : integer;
      R : integer
    ) is

      ------------------------------------------------------------
      variable old_head_pointer : ListArrayPointerType;
      variable old_tail_pointer : ListArrayPointerType;
      variable old_pop_list_pointer : ListArrayPointerType;
      variable old_err_cnt : IntegerArrayPointerType;
      variable old_drop_count : IntegerArrayPointerType;
      variable old_item_number : IntegerArrayPointerType;
      variable old_pop_count : IntegerArrayPointerType;
      variable old_check_count : IntegerArrayPointerType;
      variable old_alert_log_id_var : AlertLogIDArrayPointerType;
      variable min : integer;
      variable max : integer;
      variable len : integer;
      variable old_len : integer;
      variable old_max : integer;

    begin

      min              := minimum(L, R);
      max              := maximum(L, R);
      old_len          := array_length_var;
      old_max          := min + array_length_var - 1;
      len              := max - min + 1;
      array_length_var := len;

      if len >= old_len then
        first_index_var := min;

        old_head_pointer := head_pointer;
        head_pointer     := new ListArrayType(min to max);
        if old_head_pointer /= NULL then
          head_pointer(min to old_max) := old_head_pointer.all; -- (OldHeadPointer'range) ;
          Deallocate(old_head_pointer);
        end if;

        old_tail_pointer := tail_pointer;
        tail_pointer     := new ListArrayType(min to max);
        if old_tail_pointer /= NULL then
          tail_pointer(min to old_max) := old_tail_pointer.all;
          Deallocate(old_tail_pointer);
        end if;

        old_pop_list_pointer := pop_list_pointer;
        pop_list_pointer     := new ListArrayType(min to max);
        if old_pop_list_pointer /= NULL then
          pop_list_pointer(min to old_max) := old_pop_list_pointer.all;
          Deallocate(old_pop_list_pointer);
        end if;

        old_err_cnt := err_cnt_var;
        err_cnt_var := new IntegerArrayType'(min to max => 0);
        if old_err_cnt /= NULL then
          err_cnt_var(min to old_max) := old_err_cnt.all;
          Deallocate(old_err_cnt);
        end if;

        old_drop_count := drop_count_var;
        drop_count_var := new IntegerArrayType'(min to max => 0);
        if old_drop_count /= NULL then
          drop_count_var(min to old_max) := old_drop_count.all;
          Deallocate(old_drop_count);
        end if;

        old_item_number := item_number_var;
        item_number_var := new IntegerArrayType'(min to max => 0);
        if old_item_number /= NULL then
          item_number_var(min to old_max) := old_item_number.all;
          Deallocate(old_item_number);
        end if;

        old_pop_count := pop_count_var;
        pop_count_var := new IntegerArrayType'(min to max => 0);
        if old_pop_count /= NULL then
          pop_count_var(min to old_max) := old_pop_count.all;
          Deallocate(old_pop_count);
        end if;

        old_check_count := check_count_var;
        check_count_var := new IntegerArrayType'(min to max => 0);
        if old_check_count /= NULL then
          check_count_var(min to old_max) := old_check_count.all;
          Deallocate(old_check_count);
        end if;

        old_alert_log_id_var := alert_log_id_var;
        alert_log_id_var     := new AlertLogIDArrayType'(min to max => OSVVM_SCOREBOARD_ALERTLOG_ID);
        if old_alert_log_id_var /= NULL then
          alert_log_id_var(min to old_max) := old_alert_log_id_var.all;
          Deallocate(old_alert_log_id_var);
        end if;
      elsif len < old_len then
        report "ScoreboardGenericPkg: SetArrayIndex, new array Length <= current array length"
          severity failure;
      end if;

    end procedure SetArrayIndex;

    ------------------------------------------------------------

    procedure SetArrayIndex (R : natural) is

    ------------------------------------------------------------

    begin

      SetArrayIndex(1, R);

    end procedure SetArrayIndex;

    ------------------------------------------------------------

    procedure Deallocate is

      ------------------------------------------------------------
      variable cur_list_ptr : ListPointerType;
      variable last_list_ptr : ListPointerType;

    begin

      for index in head_pointer'range loop

        -- Deallocate contents in the scoreboards
        cur_list_ptr := head_pointer(index);

        while cur_list_ptr /= Null loop

          deallocate(cur_list_ptr.TagPtr);
          deallocate(cur_list_ptr.ExpectedPtr);
          last_list_ptr := cur_list_ptr;
          cur_list_ptr  := cur_list_ptr.NextPtr;
          Deallocate(last_list_ptr);

        end loop;

      end loop;

      for index in pop_list_pointer'range loop

        -- Deallocate PopListPointer - only has single element
        cur_list_ptr := pop_list_pointer(index);

        if cur_list_ptr /= NULL then
          deallocate(cur_list_ptr.TagPtr);
          deallocate(cur_list_ptr.ExpectedPtr);
          deallocate(cur_list_ptr);
        end if;

      end loop;

      -- Deallocate arrays of pointers
      Deallocate(head_pointer);
      Deallocate(tail_pointer);
      Deallocate(pop_list_pointer);

      -- Deallocate supporting arrays
      Deallocate(err_cnt_var);
      Deallocate(drop_count_var);
      Deallocate(item_number_var);
      Deallocate(pop_count_var);
      Deallocate(check_count_var);
      Deallocate(alert_log_id_var);

      -- Deallocate NameVar - NamePType
      name_var.Deallocate;

      array_length_var := 0;
      num_items        := 0;
      called_new_id    := FALSE;

    end procedure Deallocate;

    ------------------------------------------------------------
    -- Construct initial data structure

    procedure Initialize is

    ------------------------------------------------------------

    begin

      SetArrayIndex(1, 1);

    end procedure Initialize;

    ------------------------------------------------------------

    impure function GetArrayIndex return integer_vector is

    ------------------------------------------------------------

    begin

      return (1 => head_pointer'left, 2 => head_pointer'right);

    end function GetArrayIndex;

    ------------------------------------------------------------

    impure function GetArrayLength return natural is

    ------------------------------------------------------------

    begin

      return array_length_var;  -- HeadPointer'length ;

    end function GetArrayLength;

    ------------------------------------------------------------

    procedure SetAlertLogID (
      Index : Integer;
      A     : AlertLogIDType
    ) is

    ------------------------------------------------------------

    begin

      alert_log_id_var(Index) := A;

    end procedure SetAlertLogID;

    ------------------------------------------------------------

    procedure SetAlertLogID (A : AlertLogIDType) is

    ------------------------------------------------------------

    begin

      alert_log_id_var(first_index_var) := A;

    end procedure SetAlertLogID;

    ------------------------------------------------------------

    procedure SetAlertLogID (
      Index           : Integer;
      Name            : string;
      ParentID        : AlertLogIDType := OSVVM_SCOREBOARD_ALERTLOG_ID;
      CreateHierarchy : Boolean        := TRUE;
      DoNotReport     : Boolean        := FALSE
    ) is

      ------------------------------------------------------------
      variable report_mode : AlertLogReportModeType;

    begin

      report_mode             := ENABLED when not DoNotReport else DISABLED;
      alert_log_id_var(Index) := NewID(Name, ParentID, ReportMode => report_mode, PrintParent => PRINT_NAME, CreateHierarchy => CreateHierarchy);

    end procedure SetAlertLogID;

    ------------------------------------------------------------

    procedure SetAlertLogID (
      Name            : string;
      ParentID        : AlertLogIDType := OSVVM_SCOREBOARD_ALERTLOG_ID;
      CreateHierarchy : Boolean        := TRUE;
      DoNotReport     : Boolean        := FALSE
    ) is

      ------------------------------------------------------------
      variable report_mode : AlertLogReportModeType;

    begin

      report_mode                       := ENABLED when not DoNotReport else DISABLED;
      alert_log_id_var(first_index_var) := NewID(Name, ParentID, ReportMode => report_mode, PrintParent => PRINT_NAME, CreateHierarchy => CreateHierarchy);

    end procedure SetAlertLogID;

    ------------------------------------------------------------

    impure function GetAlertLogID (Index : Integer) return AlertLogIDType is

    ------------------------------------------------------------

    begin

      return alert_log_id_var(Index);

    end function GetAlertLogID;

    ------------------------------------------------------------

    impure function GetAlertLogID return AlertLogIDType is

    ------------------------------------------------------------

    begin

      return alert_log_id_var(first_index_var);

    end function GetAlertLogID;

    ------------------------------------------------------------

    impure function LocalOutOfRange (
      ------------------------------------------------------------
      constant Index : in integer;
      constant Name  : in string
    ) return boolean is
    begin

      return AlertIf(OSVVM_SCOREBOARD_ALERTLOG_ID, Index < head_pointer'low or Index > head_pointer'high,
         GetName & " " & Name & " Index: " & to_string(Index) &
               "is not in the range (" & to_string(head_pointer'low) &
               "to " & to_string(head_pointer'high) & ")",
         FAILURE);

    end function LocalOutOfRange;

    ------------------------------------------------------------

    procedure LocalPush (
      ------------------------------------------------------------
      constant Index : in  integer;
      constant Tag   : in  string;
      constant Item  : in  ExpectedType
    ) is

      variable expected_ptr : ExpectedPointerType;
      variable tag_ptr : line;

    begin

      if LocalOutOfRange(Index, "Push") then
        return; -- error reporting in LocalOutOfRange
      end if;

      item_number_var(Index) := item_number_var(Index) + 1;
      expected_ptr           := new ExpectedType'(Item);
      tag_ptr                := new string'(Tag);

      if head_pointer(Index) = NULL then
        -- 2015.05: allocation using ListTtype'(...) in a protected type does not work in some simulators
        -- HeadPointer(Index) := new ListType'(ItemNumberVar(Index), TagPtr, ExpectedPtr, NULL) ;
        head_pointer(Index)             := new ListType;
        head_pointer(Index).ItemNumber  := item_number_var(Index);
        head_pointer(Index).TagPtr      := tag_ptr;
        head_pointer(Index).ExpectedPtr := expected_ptr;
        head_pointer(Index).NextPtr     := NULL;
        tail_pointer(Index)             := head_pointer(Index);
      else
        -- 2015.05: allocation using ListTtype'(...) in a protected type does not work in some simulators
        -- TailPointer(Index).NextPtr := new ListType'(ItemNumberVar(Index), TagPtr, ExpectedPtr, NULL) ;
        tail_pointer(Index).NextPtr             := new ListType;
        tail_pointer(Index).NextPtr.ItemNumber  := item_number_var(Index);
        tail_pointer(Index).NextPtr.TagPtr      := tag_ptr;
        tail_pointer(Index).NextPtr.ExpectedPtr := expected_ptr;
        tail_pointer(Index).NextPtr.NextPtr     := NULL;
        tail_pointer(Index)                     := tail_pointer(Index).NextPtr;
      end if;

    end procedure LocalPush;

    ------------------------------------------------------------
    -- Array of Tagged Scoreboards

    procedure Push (
      ------------------------------------------------------------
      constant Index : in  integer;
      constant Tag   : in  string;
      constant Item  : in  ExpectedType
    ) is

      variable expected_ptr : ExpectedPointerType;
      variable tag_ptr : line;

    begin

      if LocalOutOfRange(Index, "Push") then
        return; -- error reporting in LocalOutOfRange
      end if;

      LocalPush(Index, Tag, Item);

    end procedure Push;

    ------------------------------------------------------------
    -- Array of Scoreboards, no tag

    procedure Push (
      ------------------------------------------------------------
      constant Index : in  integer;
      constant Item  : in  ExpectedType
    ) is
    begin

      if LocalOutOfRange(Index, "Push") then
        return; -- error reporting in LocalOutOfRange
      end if;

      LocalPush(Index, "", Item);

    end procedure Push;

    ------------------------------------------------------------
    -- Simple Tagged Scoreboard

    procedure Push (
      ------------------------------------------------------------
      constant Tag  : in  string;
      constant Item : in  ExpectedType
    ) is
    begin

      LocalPush(first_index_var, Tag, Item);

    end procedure Push;

    ------------------------------------------------------------
    -- Simple Scoreboard, no tag

    procedure Push (Item   : in  ExpectedType) is

    ------------------------------------------------------------

    begin

      LocalPush(first_index_var, "", Item);

    end procedure Push;

    ------------------------------------------------------------
    -- Array of Tagged Scoreboards

    impure function Push (
      ------------------------------------------------------------
      constant Index  : in  integer;
      constant Tag    : in  string;
      constant Item   : in  ExpectedType
    ) return ExpectedType is
    begin

      if LocalOutOfRange(Index, "Push") then
        return Item; -- error reporting in LocalOutOfRange
      end if;

      LocalPush(Index, Tag, Item);
      return Item;

    end function Push;

    ------------------------------------------------------------
    -- Array of Scoreboards, no tag

    impure function Push (
      ------------------------------------------------------------
      constant Index  : in  integer;
      constant Item   : in  ExpectedType
    ) return ExpectedType is
    begin

      if LocalOutOfRange(Index, "Push") then
        return Item; -- error reporting in LocalOutOfRange
      end if;

      LocalPush(Index, "", Item);
      return Item;

    end function Push;

    ------------------------------------------------------------
    -- Simple Tagged Scoreboard

    impure function Push (
      ------------------------------------------------------------
      constant Tag    : in  string;
      constant Item   : in  ExpectedType
    ) return ExpectedType is
    begin

      LocalPush(first_index_var, Tag, Item);
      return Item;

    end function Push;

    ------------------------------------------------------------
    -- Simple Scoreboard, no tag

    impure function Push (Item : ExpectedType) return ExpectedType is

    ------------------------------------------------------------

    begin

      LocalPush(first_index_var, "", Item);
      return Item;

    end function Push;

    ------------------------------------------------------------
    -- Local Only
    -- Pops highest element matching Tag into PopListPointer(Index)

    procedure LocalPop (
      Index : integer;
      Tag   : string;
      Name  : string
    ) is

      ------------------------------------------------------------
      variable cur_ptr : ListPointerType;

    begin

      if LocalOutOfRange(Index, "Pop/Check") then
        return; -- error reporting in LocalOutOfRange
      end if;

      if head_pointer(Index) = NULL then
        err_cnt_var(Index) := err_cnt_var(Index) + 1;
        Alert(alert_log_id_var(Index), GetName & " Empty during " & Name, FAILURE);
        return;
      end if;

      pop_count_var(Index) := pop_count_var(Index) + 1;
      -- deallocate previous pointer
      if pop_list_pointer(Index) /= NULL then
        deallocate(pop_list_pointer(Index).TagPtr);
        deallocate(pop_list_pointer(Index).ExpectedPtr);
        deallocate(pop_list_pointer(Index));
      end if;

      -- Descend to find Tag field and extract
      cur_ptr := head_pointer(Index);

      if cur_ptr.TagPtr.all = Tag then
        -- Non-tagged scoreboards find this one.
        pop_list_pointer(Index) := head_pointer(Index);
        head_pointer(Index)     := head_pointer(Index).NextPtr;
      else

        loop

          if cur_ptr.NextPtr = NULL then
            err_cnt_var(Index) := err_cnt_var(Index) + 1;
            Alert(alert_log_id_var(Index), GetName & " Pop/Check (" & Name & "), tag: " & Tag & " not found", FAILURE);
            exit;
          elsif cur_ptr.NextPtr.TagPtr.all = Tag then
            pop_list_pointer(Index) := cur_ptr.NextPtr;
            cur_ptr.NextPtr         := cur_ptr.NextPtr.NextPtr;
            if cur_ptr.NextPtr = NULL then
              tail_pointer(Index) := cur_ptr;
            end if;
            exit;
          else
            cur_ptr := cur_ptr.NextPtr;
          end if;

        end loop;

      end if;

    end procedure LocalPop;

    ------------------------------------------------------------
    -- Local Only

    procedure LocalCheck (
      ------------------------------------------------------------
      constant Index          : in    integer;
      constant ActualData     : in    ActualType;
      variable FoundError     : inout boolean;
      constant ExpectedInFIFO : in    boolean := TRUE
    ) is

      variable expected_ptr    : ExpectedPointerType;
      variable current_item  : integer;
      variable write_buf : line;
      variable passed_flag_enabled : boolean;

    begin

      check_count_var(Index) := check_count_var(Index) + 1;
      expected_ptr           := pop_list_pointer(Index).ExpectedPtr;
      current_item           := pop_list_pointer(Index).ItemNumber;

      passed_flag_enabled := GetLogEnable(alert_log_id_var(Index), PASSED);

      if not Match(ActualData, expected_ptr.all) then
        err_cnt_var(Index) := err_cnt_var(Index) + 1;
        FoundError         := TRUE;
        IncAffirmCount(alert_log_id_var(Index));
      else
        FoundError := FALSE;
        if not passed_flag_enabled then
          IncAffirmPassedCount(alert_log_id_var(Index));
        end if;
      end if;

      --      IncAffirmCount(AlertLogIDVar(Index)) ;

      --      if FoundError or ReportModeVar = REPORT_ALL then
      if FoundError or passed_flag_enabled then
        if alert_log_id_var(Index) = OSVVM_SCOREBOARD_ALERTLOG_ID  then
          write(write_buf, GetName(DefaultName => "Scoreboard"));
        else
          write(write_buf, GetName(DefaultName => ""));
        end if;
        if array_length_var > 1 and print_index_var then
          write(write_buf, " (" & to_string(Index) & ") ");
        end if;
        if ExpectedInFIFO then
          write(write_buf, "   Received: " & actual_to_string(ActualData));
          if FoundError then
            write(write_buf, "   Expected: " & expected_to_string(expected_ptr.all));
          end if;
        else
          write(write_buf, "   Received: " & expected_to_string(expected_ptr.all));
          if FoundError then
            write(write_buf, "   Expected: " & actual_to_string(ActualData));
          end if;
        end if;
        if pop_list_pointer(Index).TagPtr.all /= "" then
          write(write_buf, "   Tag: " & pop_list_pointer(Index).TagPtr.all);
        end if;
        write(write_buf, "   Item Number: " & to_string(current_item));
        if FoundError then
          if report_mode_var /= REPORT_NONE then
            -- Affirmation Failed
            Alert(alert_log_id_var(Index), write_buf.all, ERROR);
          else
            -- Affirmation Failed, but silent, unless in DEBUG mode
            Log(alert_log_id_var(Index), "ERROR " & write_buf.all, DEBUG);
            IncAlertCount(alert_log_id_var(Index));  -- Silent Counted Alert
          end if;
        else
          -- Affirmation passed, PASSED flag increments AffirmCount
          Log(alert_log_id_var(Index), write_buf.all, PASSED);
        end if;
        deallocate(write_buf);
      end if;

    end procedure LocalCheck;

    ------------------------------------------------------------
    -- Array of Tagged Scoreboards

    procedure Check (
      ------------------------------------------------------------
      constant Index      : in  integer;
      constant Tag        : in  string;
      constant ActualData : in  ActualType
    ) is

      variable found_error   : boolean;

    begin

      if LocalOutOfRange(Index, "Check") then
        return; -- error reporting in LocalOutOfRange
      end if;

      LocalPop(Index, Tag, "Check");
      LocalCheck(Index, ActualData, found_error);

    end procedure Check;

    ------------------------------------------------------------
    -- Array of Scoreboards, no tag

    procedure Check (
      ------------------------------------------------------------
      constant Index      : in  integer;
      constant ActualData : in  ActualType
    ) is

      variable found_error   : boolean;

    begin

      if LocalOutOfRange(Index, "Check") then
        return; -- error reporting in LocalOutOfRange
      end if;

      LocalPop(Index, "", "Check");
      LocalCheck(Index, ActualData, found_error);

    end procedure Check;

    ------------------------------------------------------------
    -- Simple Tagged Scoreboard

    procedure Check (
      ------------------------------------------------------------
      constant Tag        : in  string;
      constant ActualData : in  ActualType
    ) is

      variable found_error   : boolean;

    begin

      LocalPop(first_index_var, Tag, "Check");
      LocalCheck(first_index_var, ActualData, found_error);

    end procedure Check;

    ------------------------------------------------------------
    -- Simple Scoreboard, no tag

    procedure Check (ActualData : ActualType) is

      ------------------------------------------------------------
      variable found_error   : boolean;

    begin

      LocalPop(first_index_var, "", "Check");
      LocalCheck(first_index_var, ActualData, found_error);

    end procedure Check;

    ------------------------------------------------------------
    -- Array of Tagged Scoreboards

    impure function Check (
      ------------------------------------------------------------
      constant Index        : in  integer;
      constant Tag          : in  string;
      constant ActualData   : in  ActualType
    ) return boolean is

      variable found_error   : boolean;

    begin

      if LocalOutOfRange(Index, "Function Check") then
        return FALSE; -- error reporting in LocalOutOfRange
      end if;

      LocalPop(Index, Tag, "Check");
      LocalCheck(Index, ActualData, found_error);
      return not found_error;

    end function Check;

    ------------------------------------------------------------
    -- Array of Scoreboards, no tag

    impure function Check (
      ------------------------------------------------------------
      constant Index        : in  integer;
      constant ActualData   : in  ActualType
    ) return boolean is

      variable found_error   : boolean;

    begin

      if LocalOutOfRange(Index, "Function Check") then
        return FALSE; -- error reporting in LocalOutOfRange
      end if;

      LocalPop(Index, "", "Check");
      LocalCheck(Index, ActualData, found_error);
      return not found_error;

    end function Check;

    ------------------------------------------------------------
    -- Simple Tagged Scoreboard

    impure function Check (
      ------------------------------------------------------------
      constant Tag          : in  string;
      constant ActualData   : in  ActualType
    ) return boolean is

      variable found_error   : boolean;

    begin

      LocalPop(first_index_var, Tag, "Check");
      LocalCheck(first_index_var, ActualData, found_error);
      return not found_error;

    end function Check;

    ------------------------------------------------------------
    -- Simple Scoreboard, no tag

    impure function Check (ActualData : ActualType) return boolean is

      ------------------------------------------------------------
      variable found_error   : boolean;

    begin

      LocalPop(first_index_var, "", "Check");
      LocalCheck(first_index_var, ActualData, found_error);
      return not found_error;

    end function Check;

    ------------------------------------------------------------
    -- Scoreboard Store.  Index. Tag.

    impure function CheckExpected (
      ------------------------------------------------------------
      constant Index        : in  integer;
      constant Tag          : in  string;
      constant ExpectedData : in  ActualType
    ) return boolean is

      variable found_error   : boolean;

    begin

      if LocalOutOfRange(Index, "Function Check") then
        return FALSE; -- error reporting in LocalOutOfRange
      end if;

      LocalPop(Index, Tag, "Check");
      LocalCheck(Index, ExpectedData, found_error, ExpectedInFIFO => FALSE);
      return not found_error;

    end function CheckExpected;

    ------------------------------------------------------------
    -- Array of Tagged Scoreboards

    procedure Pop (
      ------------------------------------------------------------
      constant Index : in  integer;
      constant Tag   : in  string;
      variable Item  : out  ExpectedType
    ) is
    begin

      if LocalOutOfRange(Index, "Pop") then
        return; -- error reporting in LocalOutOfRange
      end if;

      LocalPop(Index, Tag, "Pop");
      Item := pop_list_pointer(Index).ExpectedPtr.all;

    end procedure Pop;

    ------------------------------------------------------------
    -- Array of Scoreboards, no tag

    procedure Pop (
      ------------------------------------------------------------
      constant Index : in  integer;
      variable Item  : out  ExpectedType
    ) is
    begin

      if LocalOutOfRange(Index, "Pop") then
        return; -- error reporting in LocalOutOfRange
      end if;

      LocalPop(Index, "", "Pop");
      Item := pop_list_pointer(Index).ExpectedPtr.all;

    end procedure Pop;

    ------------------------------------------------------------
    -- Simple Tagged Scoreboard

    procedure Pop (
      ------------------------------------------------------------
      constant Tag  : in  string;
      variable Item : out  ExpectedType
    ) is
    begin

      LocalPop(first_index_var, Tag, "Pop");
      Item := pop_list_pointer(first_index_var).ExpectedPtr.all;

    end procedure Pop;

    ------------------------------------------------------------
    -- Simple Scoreboard, no tag

    procedure Pop (variable Item : out  ExpectedType) is

    ------------------------------------------------------------

    begin

      LocalPop(first_index_var, "", "Pop");
      Item := pop_list_pointer(first_index_var).ExpectedPtr.all;

    end procedure Pop;

    ------------------------------------------------------------
    -- Array of Tagged Scoreboards

    impure function Pop (
      ------------------------------------------------------------
      constant Index  : in  integer;
      constant Tag    : in  string
    ) return ExpectedType is
    begin

      if LocalOutOfRange(Index, "Pop") then
        -- error reporting in LocalOutOfRange
        return pop_list_pointer(first_index_var).ExpectedPtr.all;
      end if;

      LocalPop(Index, Tag, "Pop");
      return pop_list_pointer(Index).ExpectedPtr.all;

    end function Pop;

    ------------------------------------------------------------
    -- Array of Scoreboards, no tag

    impure function Pop (Index : integer) return ExpectedType is

    ------------------------------------------------------------

    begin

      if LocalOutOfRange(Index, "Pop") then
        -- error reporting in LocalOutOfRange
        return pop_list_pointer(first_index_var).ExpectedPtr.all;
      end if;

      LocalPop(Index, "", "Pop");
      return pop_list_pointer(Index).ExpectedPtr.all;

    end function Pop;

    ------------------------------------------------------------
    -- Simple Tagged Scoreboard

    impure function Pop (
      ------------------------------------------------------------
      constant Tag : in  string
    ) return ExpectedType is
    begin

      LocalPop(first_index_var, Tag, "Pop");
      return pop_list_pointer(first_index_var).ExpectedPtr.all;

    end function Pop;

    ------------------------------------------------------------
    -- Simple Scoreboard, no tag

    impure function Pop return ExpectedType is

    ------------------------------------------------------------

    begin

      LocalPop(first_index_var, "", "Pop");
      return pop_list_pointer(first_index_var).ExpectedPtr.all;

    end function Pop;

    ------------------------------------------------------------
    -- Local Only similar to LocalPop
    -- Returns a pointer to the highest element matching Tag

    impure function LocalPeek (
      Index : integer;
      Tag : string
    ) return ListPointerType is

      ------------------------------------------------------------
      variable cur_ptr : ListPointerType;

    begin

      --!! LocalPeek does this, but so do each of the indexed calls
      --!!      if LocalOutOfRange(Index, "Peek") then
      --!!        return NULL ; -- error reporting in LocalOutOfRange
      --!!      end if ;
      if head_pointer(Index) = NULL then
        err_cnt_var(Index) := err_cnt_var(Index) + 1;
        Alert(alert_log_id_var(Index), GetName & " Empty during Peek", FAILURE);
        return NULL;
      end if;

      -- Descend to find Tag field and extract
      cur_ptr := head_pointer(Index);

      if cur_ptr.TagPtr.all = Tag then
        -- Non-tagged scoreboards find this one.
        return cur_ptr;
      else

        loop

          if cur_ptr.NextPtr = NULL then
            err_cnt_var(Index) := err_cnt_var(Index) + 1;
            Alert(alert_log_id_var(Index), GetName & " Peek, tag: " & Tag & " not found", FAILURE);
            return NULL;
          elsif cur_ptr.NextPtr.TagPtr.all = Tag then
            return cur_ptr;
          else
            cur_ptr := cur_ptr.NextPtr;
          end if;

        end loop;

      end if;

    end function LocalPeek;

    ------------------------------------------------------------
    -- Array of Tagged Scoreboards

    procedure Peek (
      ------------------------------------------------------------
      constant Index : in  integer;
      constant Tag   : in  string;
      variable Item  : out ExpectedType
    ) is

      variable cur_ptr : ListPointerType;

    begin

      if LocalOutOfRange(Index, "Peek") then
        return; -- error reporting in LocalOutOfRange
      end if;

      cur_ptr := LocalPeek(Index, Tag);

      if cur_ptr /= NULL then
        Item := cur_ptr.ExpectedPtr.all;
      end if;

    end procedure Peek;

    ------------------------------------------------------------
    -- Array of Scoreboards, no tag

    procedure Peek (
      ------------------------------------------------------------
      constant Index : in  integer;
      variable Item  : out  ExpectedType
    ) is

      variable cur_ptr : ListPointerType;

    begin

      if LocalOutOfRange(Index, "Peek") then
        return; -- error reporting in LocalOutOfRange
      end if;

      cur_ptr := LocalPeek(Index, "");

      if cur_ptr /= NULL then
        Item := cur_ptr.ExpectedPtr.all;
      end if;

    end procedure Peek;

    ------------------------------------------------------------
    -- Simple Tagged Scoreboard

    procedure Peek (
      ------------------------------------------------------------
      constant Tag  : in  string;
      variable Item : out  ExpectedType
    ) is

      variable cur_ptr : ListPointerType;

    begin

      cur_ptr := LocalPeek(first_index_var, Tag);

      if cur_ptr /= NULL then
        Item := cur_ptr.ExpectedPtr.all;
      end if;

    end procedure Peek;

    ------------------------------------------------------------
    -- Simple Scoreboard, no tag

    procedure Peek (variable Item : out  ExpectedType) is

      ------------------------------------------------------------
      variable cur_ptr : ListPointerType;

    begin

      cur_ptr := LocalPeek(first_index_var, "");

      if cur_ptr /= NULL then
        Item := cur_ptr.ExpectedPtr.all;
      end if;

    end procedure Peek;

    ------------------------------------------------------------
    -- Array of Tagged Scoreboards

    impure function Peek (
      ------------------------------------------------------------
      constant Index  : in  integer;
      constant Tag    : in  string
    ) return ExpectedType is

      variable cur_ptr : ListPointerType;

    begin

      if LocalOutOfRange(Index, "Peek") then
        -- error reporting in LocalOutOfRange
        return pop_list_pointer(first_index_var).ExpectedPtr.all;
      end if;

      cur_ptr := LocalPeek(Index, Tag);

      if cur_ptr /= NULL then
        return cur_ptr.ExpectedPtr.all;
      else
        -- Already issued failure, continuing for debug only
        return pop_list_pointer(first_index_var).ExpectedPtr.all;
      end if;

    end function Peek;

    ------------------------------------------------------------
    -- Array of Scoreboards, no tag

    impure function Peek (Index : integer) return ExpectedType is

      ------------------------------------------------------------
      variable cur_ptr : ListPointerType;

    begin

      if LocalOutOfRange(Index, "Peek") then
        -- error reporting in LocalOutOfRange
        return pop_list_pointer(first_index_var).ExpectedPtr.all;
      end if;

      cur_ptr := LocalPeek(Index, "");

      if cur_ptr /= NULL then
        return cur_ptr.ExpectedPtr.all;
      else
        -- Already issued failure, continuing for debug only
        return pop_list_pointer(first_index_var).ExpectedPtr.all;
      end if;

    end function Peek;

    ------------------------------------------------------------
    -- Simple Tagged Scoreboard

    impure function Peek (
      ------------------------------------------------------------
      constant Tag : in  string
    ) return ExpectedType is

      variable cur_ptr : ListPointerType;

    begin

      cur_ptr := LocalPeek(first_index_var, Tag);

      if cur_ptr /= NULL then
        return cur_ptr.ExpectedPtr.all;
      else
        -- Already issued failure, continuing for debug only
        return pop_list_pointer(first_index_var).ExpectedPtr.all;
      end if;

    end function Peek;

    ------------------------------------------------------------
    -- Simple Scoreboard, no tag

    impure function Peek return ExpectedType is

      ------------------------------------------------------------
      variable cur_ptr : ListPointerType;

    begin

      cur_ptr := LocalPeek(first_index_var, "");

      if cur_ptr /= NULL then
        return cur_ptr.ExpectedPtr.all;
      else
        -- Already issued failure, continuing for debug only
        return pop_list_pointer(first_index_var).ExpectedPtr.all;
      end if;

    end function Peek;

    ------------------------------------------------------------
    -- Array of Tagged Scoreboards

    impure function Empty (
      Index  : integer;
      Tag : String
    ) return boolean is

      ------------------------------------------------------------
      variable cur_ptr : ListPointerType;

    begin

      cur_ptr := head_pointer(Index);

      while cur_ptr /= NULL loop

        if cur_ptr.TagPtr.all = Tag then
          return FALSE;   -- Found Tag
        end if;

        cur_ptr := cur_ptr.NextPtr;

      end loop;

      return TRUE;  -- Tag not found

    end function Empty;

    ------------------------------------------------------------
    -- Array of Scoreboards, no tag

    impure function Empty (Index  : integer) return boolean is

    ------------------------------------------------------------

    begin

      return head_pointer(Index) = NULL;

    end function Empty;

    ------------------------------------------------------------
    -- Simple Tagged Scoreboard

    impure function Empty (Tag : String) return boolean is

      ------------------------------------------------------------
      variable cur_ptr : ListPointerType;

    begin

      return Empty(first_index_var, Tag);

    end function Empty;

    ------------------------------------------------------------
    -- Simple Scoreboard, no tag

    impure function Empty return boolean is

    ------------------------------------------------------------

    begin

      return head_pointer(first_index_var) = NULL;

    end function Empty;

    ------------------------------------------------------------

    procedure CheckFinish (
      ------------------------------------------------------------
      Index            : integer;
      FinishCheckCount : integer;
      FinishEmpty      : boolean
    ) is

      variable empty_error : Boolean;
      variable write_buf : line;

    begin

      if alert_log_id_var(Index) = OSVVM_SCOREBOARD_ALERTLOG_ID  then
        write(write_buf, GetName(DefaultName => "Scoreboard"));
      else
        write(write_buf, GetName(DefaultName => ""));
      end if;

      if array_length_var > 1 then
        if write_buf.all /= "" then
          swrite(write_buf, " ");
        end if;
        write(write_buf, "Index(" & to_string(Index) & "),  ");
      else
        if write_buf.all /= "" then
          swrite(write_buf, ",  ");
        end if;
      end if;

      if FinishEmpty then
        AffirmIf(alert_log_id_var(Index), Empty(Index), write_buf.all & "Checking Empty: " & to_string(Empty(Index)) &
                 "  FinishEmpty: " & to_string(FinishEmpty));
        if not Empty(Index) then
          -- Increment internal count on FinishEmpty Error
          err_cnt_var(Index) := err_cnt_var(Index) + 1;
        end if;
      end if;

      AffirmIf(alert_log_id_var(Index), check_count_var(Index) >= FinishCheckCount, write_buf.all &
               "Checking CheckCount: " & to_string(check_count_var(Index)) &
               " >= Expected: " & to_string(FinishCheckCount));

      if not (check_count_var(Index) >= FinishCheckCount) then
        -- Increment internal count on FinishCheckCount Error
        err_cnt_var(Index) := err_cnt_var(Index) + 1;
      end if;

      deallocate(write_buf);

    end procedure CheckFinish;

    ------------------------------------------------------------

    procedure CheckFinish (
      ------------------------------------------------------------
      FinishCheckCount : integer;
      FinishEmpty      : boolean
    ) is
    begin

      for alert_log_id in alert_log_id_var'range loop

        CheckFinish(alert_log_id, FinishCheckCount, FinishEmpty);

      end loop;

    end procedure CheckFinish;

    ------------------------------------------------------------

    impure function GetErrorCount (Index : integer) return integer is

    ------------------------------------------------------------

    begin

      return err_cnt_var(Index);

    end function GetErrorCount;

    ------------------------------------------------------------

    impure function GetErrorCount return integer is

      ------------------------------------------------------------
      variable total_error_count : integer := 0;

    begin

      for index in alert_log_id_var'range loop

        total_error_count := total_error_count + GetErrorCount(index);

      end loop;

      return total_error_count;

    end function GetErrorCount;

    ------------------------------------------------------------

    procedure IncErrorCount (Index  : integer) is

    ------------------------------------------------------------

    begin

      err_cnt_var(Index) := err_cnt_var(Index) + 1;
      IncAlertCount(alert_log_id_var(Index), ERROR);

    end IncErrorCount;

    ------------------------------------------------------------

    procedure IncErrorCount is

    ------------------------------------------------------------

    begin

      err_cnt_var(first_index_var) := err_cnt_var(first_index_var) + 1;
      IncAlertCount(alert_log_id_var(first_index_var), ERROR);

    end IncErrorCount;

    ------------------------------------------------------------

    procedure SetErrorCountZero (Index  : integer) is

    ------------------------------------------------------------

    begin

      err_cnt_var(Index) := 0;

    end procedure SetErrorCountZero;

    ------------------------------------------------------------

    procedure SetErrorCountZero is

    ------------------------------------------------------------

    begin

      err_cnt_var(first_index_var) := 0;

    end procedure SetErrorCountZero;

    ------------------------------------------------------------

    procedure SetCheckCountZero (Index  : integer) is

    ------------------------------------------------------------

    begin

      check_count_var(Index) := 0;

    end procedure SetCheckCountZero;

    ------------------------------------------------------------

    procedure SetCheckCountZero is

    ------------------------------------------------------------

    begin

      check_count_var(first_index_var) := 0;

    end procedure SetCheckCountZero;

    ------------------------------------------------------------

    impure function GetItemCount (Index  : integer) return integer is

    ------------------------------------------------------------

    begin

      return item_number_var(Index);

    end function GetItemCount;

    ------------------------------------------------------------

    impure function GetItemCount return integer is

    ------------------------------------------------------------

    begin

      return item_number_var(first_index_var);

    end function GetItemCount;

    ------------------------------------------------------------

    impure function GetPushCount (Index  : integer) return integer is

    ------------------------------------------------------------

    begin

      return item_number_var(Index);

    end function GetPushCount;

    ------------------------------------------------------------

    impure function GetPushCount return integer is

    ------------------------------------------------------------

    begin

      return item_number_var(first_index_var);

    end function GetPushCount;

    ------------------------------------------------------------

    impure function GetPopCount (Index  : integer) return integer is

    ------------------------------------------------------------

    begin

      return pop_count_var(Index);

    end function GetPopCount;

    ------------------------------------------------------------

    impure function GetPopCount return integer is

    ------------------------------------------------------------

    begin

      return pop_count_var(first_index_var);

    end function GetPopCount;

    ------------------------------------------------------------

    impure function GetFifoCount (Index  : integer) return integer is

    ------------------------------------------------------------

    begin

      return item_number_var(Index) - pop_count_var(Index) - drop_count_var(Index);

    end function GetFifoCount;

    ------------------------------------------------------------

    impure function GetFifoCount return integer is

    ------------------------------------------------------------

    begin

      return GetFifoCount(first_index_var);

    end function GetFifoCount;

    ------------------------------------------------------------

    impure function GetCheckCount (Index  : integer) return integer is

    ------------------------------------------------------------

    begin

      return check_count_var(Index);

    end function GetCheckCount;

    ------------------------------------------------------------

    impure function GetCheckCount return integer is

    ------------------------------------------------------------

    begin

      return check_count_var(first_index_var);

    end function GetCheckCount;

    ------------------------------------------------------------

    impure function GetDropCount (Index  : integer) return integer is

    ------------------------------------------------------------

    begin

      return drop_count_var(Index);

    end function GetDropCount;

    ------------------------------------------------------------

    impure function GetDropCount return integer is

    ------------------------------------------------------------

    begin

      return drop_count_var(first_index_var);

    end function GetDropCount;

    ------------------------------------------------------------

    procedure SetFinish (
      ------------------------------------------------------------
      Index       : integer;
      FCheckCount : integer;
      FEmpty      : boolean := TRUE;
      FStatus     : boolean := TRUE
    ) is
    begin

      Alert(alert_log_id_var(Index), "OSVVM.ScoreboardGenericPkg.SetFinish: Deprecated and removed.  See CheckFinish", ERROR);

    end procedure SetFinish;

    ------------------------------------------------------------

    procedure SetFinish (
      ------------------------------------------------------------
      FCheckCount : integer;
      FEmpty      : boolean := TRUE;
      FStatus     : boolean := TRUE
    ) is
    begin

      SetFinish(first_index_var, FCheckCount, FEmpty, FStatus);

    end procedure SetFinish;

    ------------------------------------------------------------
    -- Array of Tagged Scoreboards
    -- Find Element with Matching Tag and ActualData
    -- Returns integer'left if no match found

    impure function Find (
      ------------------------------------------------------------
      constant Index       :  in  integer;
      constant Tag         :  in  string;
      constant ActualData  :  in  ActualType
    ) return integer is

      variable cur_ptr : ListPointerType;

    begin

      if LocalOutOfRange(Index, "Find") then
        return integer'left; -- error reporting in LocalOutOfRange
      end if;

      cur_ptr := head_pointer(Index);

      loop

        if cur_ptr = NULL then
          -- Failed to find it
          err_cnt_var(Index) := err_cnt_var(Index) + 1;
          if Tag /= "" then
            Alert(alert_log_id_var(Index),
                  GetName & " Did not find Tag: " & Tag & " and Actual Data: " & actual_to_string(ActualData),
                  FAILURE);
          else
            Alert(alert_log_id_var(Index),
                  GetName & " Did not find Actual Data: " & actual_to_string(ActualData),
                  FAILURE);
          end if;
          return integer'left;
        elsif cur_ptr.TagPtr.all = Tag and
              Match(ActualData, cur_ptr.ExpectedPtr.all) then
          -- Found it.  Return Index.
          return cur_ptr.ItemNumber;
        else  -- Descend
          cur_ptr := cur_ptr.NextPtr;
        end if;

      end loop;

    end function Find;

    ------------------------------------------------------------
    -- Array of Simple Scoreboards
    -- Find Element with Matching ActualData

    impure function Find (
      ------------------------------------------------------------
      constant Index       :  in  integer;
      constant ActualData  :  in  ActualType
    ) return integer is
    begin

      return Find(Index, "", ActualData);

    end function Find;

    ------------------------------------------------------------
    -- Tagged Scoreboard
    -- Find Element with Matching ActualData

    impure function Find (
      ------------------------------------------------------------
      constant Tag         :  in  string;
      constant ActualData  :  in  ActualType
    ) return integer is
    begin

      return Find(first_index_var, Tag, ActualData);

    end function Find;

    ------------------------------------------------------------
    -- Simple Scoreboard
    -- Find Element with Matching ActualData

    impure function Find (
      ------------------------------------------------------------
      constant ActualData  :  in  ActualType
    ) return integer is
    begin

      return Find(first_index_var, "", ActualData);

    end function Find;

    ------------------------------------------------------------
    -- Array of Tagged Scoreboards
    -- Flush Remove elements with tag whose itemNumber is <= ItemNumber parameter

    procedure Flush (
      ------------------------------------------------------------
      constant Index      :  in  integer;
      constant Tag        :  in  string;
      constant ItemNumber :  in  integer
    ) is

      variable cur_ptr : ListPointerType;
      variable remove_ptr : ListPointerType;
      variable last_ptr : ListPointerType;

    begin

      if LocalOutOfRange(Index, "Flush") then
        return; -- error reporting in LocalOutOfRange
      end if;

      cur_ptr  := head_pointer(Index);
      last_ptr := NULL;

      loop

        if cur_ptr = NULL then
          -- Done
          return;
        elsif cur_ptr.TagPtr.all = Tag then
          if ItemNumber >= cur_ptr.ItemNumber then
            -- remove it
            remove_ptr := cur_ptr;
            if cur_ptr = tail_pointer(Index) then
              tail_pointer(Index) := last_ptr;
            end if;
            if cur_ptr = head_pointer(Index) then
              head_pointer(Index) := cur_ptr.NextPtr;
            else -- if LastPtr /= NULL then
              last_ptr.NextPtr := last_ptr.NextPtr.NextPtr;
            end if;
            cur_ptr := cur_ptr.NextPtr;
            -- LastPtr := LastPtr ; -- no change
            drop_count_var(Index) := drop_count_var(Index) + 1;
            deallocate(remove_ptr.TagPtr);
            deallocate(remove_ptr.ExpectedPtr);
            deallocate(remove_ptr);
          else
            -- Done
            return;
          end if;
        else
          -- Descend
          last_ptr := cur_ptr;
          cur_ptr  := cur_ptr.NextPtr;
        end if;

      end loop;

    end procedure Flush;

    ------------------------------------------------------------
    -- Tagged Scoreboard
    -- Flush Remove elements with tag whose itemNumber is <= ItemNumber parameter

    procedure Flush (
      ------------------------------------------------------------
      constant Tag        :  in  string;
      constant ItemNumber :  in  integer
    ) is
    begin

      Flush(first_index_var, Tag, ItemNumber);

    end procedure Flush;

    ------------------------------------------------------------
    -- Array of Simple Scoreboards
    -- Flush - Remove Elements upto and including the one with ItemNumber

    procedure Flush (
      ------------------------------------------------------------
      constant Index      :  in  integer;
      constant ItemNumber :  in  integer
    ) is

      variable cur_ptr : ListPointerType;

    begin

      if LocalOutOfRange(Index, "Find") then
        return; -- error reporting in LocalOutOfRange
      end if;

      cur_ptr := head_pointer(Index);

      loop

        if cur_ptr = NULL then
          -- Done
          return;
        elsif ItemNumber >= cur_ptr.ItemNumber then
          -- Descend, Check Tail, Deallocate
          head_pointer(Index) := head_pointer(Index).NextPtr;
          if cur_ptr = tail_pointer(Index) then
            tail_pointer(Index) := NULL;
          end if;
          drop_count_var(Index) := drop_count_var(Index) + 1;
          deallocate(cur_ptr.TagPtr);
          deallocate(cur_ptr.ExpectedPtr);
          deallocate(cur_ptr);
          cur_ptr               := head_pointer(Index);
        else
          -- Done
          return;
        end if;

      end loop;

    end procedure Flush;

    ------------------------------------------------------------
    -- Simple Scoreboard
    -- Flush - Remove Elements upto and including the one with ItemNumber

    procedure Flush (
      ------------------------------------------------------------
      constant ItemNumber :  in  integer
    ) is
    begin

      Flush(first_index_var, ItemNumber);

    end procedure Flush;

    ------------------------------------------------------------

    impure function GotScoreboards return boolean is

    ------------------------------------------------------------

    begin

      return called_new_id;

    end function GotScoreboards;

    ------------------------------------------------------------
    --  pt local

    procedure WriteScoreboardYaml (
      Index : integer; file CovYamlFile : text) is

      ------------------------------------------------------------
      variable buf       : line;
      constant NAME_PREFIX : string := "  ";

    begin

      write(buf, NAME_PREFIX & "- Name:         " & '"' & string'(GetAlertLogName(alert_log_id_var(Index))) & '"' & LF);
      write(buf, NAME_PREFIX & "  ItemCount:    " & '"' & to_string(item_number_var(Index))       & '"' & LF);
      write(buf, NAME_PREFIX & "  ErrorCount:   " & '"' & to_string(err_cnt_var(Index))           & '"' & LF);
      write(buf, NAME_PREFIX & "  ItemsChecked: " & '"' & to_string(check_count_var(Index))       & '"' & LF);
      write(buf, NAME_PREFIX & "  ItemsPopped:  " & '"' & to_string(pop_count_var(Index))         & '"' & LF);
      write(buf, NAME_PREFIX & "  ItemsDropped: " & '"' & to_string(drop_count_var(Index))        & '"' & LF);
      write(buf, NAME_PREFIX & "  FifoCount: "    & '"' & to_string(GetFifoCount(Index))        & '"');
      writeline(CovYamlFile, buf);

    end procedure WriteScoreboardYaml;

    ------------------------------------------------------------

    procedure WriteScoreboardYaml (
      FileName : string         := "";
      OpenKind : File_Open_Kind := WRITE_MODE
    ) is

      ------------------------------------------------------------
      constant RESOLVED_FILE_NAME : string := IfElse(FileName = "", OSVVM_OUTPUT_DIRECTORY & GetAlertLogName & "_sb.yml", FileName);

      file SbYamlFile : text open openkind is RESOLVED_FILE_NAME;
      variable buf : line;

    begin

      if alert_log_id_var = NULL or alert_log_id_var'length <= 0 then
        Alert("Scoreboard.WriteScoreboardYaml: no scoreboards defined ", ERROR);
        return;
      end if;

      swrite(buf, "Version: 1.1" & LF);
      swrite(buf, "TestCase: " & '"' & GetAlertLogName & '"' & LF);
      swrite(buf, "Scoreboards: ");
      writeline(SbYamlFile, buf);

      if called_new_id then
        -- Used by singleton
        for i in 1 to num_items loop

          WriteScoreboardYaml(i, SbYamlFile);

        end loop;

      else
        -- Used by PT method, but not singleton
        for i in alert_log_id_var'range loop

          WriteScoreboardYaml(i, SbYamlFile);

        end loop;

      end if;

      file_close(SbYamlFile);

    end procedure WriteScoreboardYaml;

    ------------------------------------------------------------
    ------------------------------------------------------------
    -- Remaining Deprecated.
    ------------------------------------------------------------
    ------------------------------------------------------------

    ------------------------------------------------------------
    -- Deprecated.  Maintained for backward compatibility.
    -- Use TranscriptPkg.TranscriptOpen

    procedure FileOpen (
      FileName : string;
      OpenKind : File_Open_Kind
    ) is

    ------------------------------------------------------------

    begin

      -- WriteFileInit := TRUE ;
      -- file_open( WriteFile , FileName , OpenKind );
      TranscriptOpen(FileName, OpenKind);

    end procedure FileOpen;

    ------------------------------------------------------------
    -- Deprecated.  Maintained for backward compatibility.

    procedure PutExpectedData (ExpectedData : ExpectedType) is

    ------------------------------------------------------------

    begin

      Push(ExpectedData);

    end procedure PutExpectedData;

    ------------------------------------------------------------
    -- Deprecated.  Maintained for backward compatibility.

    procedure CheckActualData (ActualData : ActualType) is

    ------------------------------------------------------------

    begin

      Check(ActualData);

    end procedure CheckActualData;

    ------------------------------------------------------------
    -- Deprecated.  Maintained for backward compatibility.

    impure function GetItemNumber return integer is

    ------------------------------------------------------------

    begin

      return GetItemCount(first_index_var);

    end GetItemNumber;

    ------------------------------------------------------------
    -- Deprecated.  Maintained for backward compatibility.

    procedure SetMessage (MessageIn : String) is

    ------------------------------------------------------------

    begin

      -- deallocate(Message) ;
      -- Message := new string'(MessageIn) ;
      SetName(MessageIn);

    end procedure SetMessage;

    ------------------------------------------------------------
    -- Deprecated.  Maintained for backward compatibility.

    impure function GetMessage return string is

    ------------------------------------------------------------

    begin

      -- return Message.all ;
      return GetName("Scoreboard");

    end function GetMessage;

  --!!    ------------------------------------------------------------
  --!!    -- Deprecated Call to NewID, refactored to call new version of NewID
  --!!    impure function NewID (Name : String ; ParentAlertLogID : AlertLogIDType; DoNotReport : Boolean) return ScoreboardIDType is
  --!!    ------------------------------------------------------------
  --!!      variable ReportMode : AlertLogReportModeType ;
  --!!    begin
  --!!      ReportMode := ENABLED when not DoNotReport else DISABLED ;
  --!!      return NewID(Name, ParentAlertLogID, ReportMode => ReportMode) ;
  --!!    end function NewID ;
  --!!
  --!!    ------------------------------------------------------------
  --!!    -- Deprecated Call to NewID, refactored to call new version of NewID
  --!!    -- Vector: 1 to Size
  --!!    impure function NewID (Name : String ; Size : positive ; ParentAlertLogID : AlertLogIDType; DoNotReport : Boolean) return ScoreboardIDArrayType is
  --!!    ------------------------------------------------------------
  --!!      variable ReportMode : AlertLogReportModeType ;
  --!!    begin
  --!!      ReportMode := ENABLED when not DoNotReport else DISABLED ;
  --!!      return NewID(Name, (1, Size) , ParentAlertLogID, ReportMode => ReportMode) ;
  --!!    end function NewID ;
  --!!
  --!!    ------------------------------------------------------------
  --!!    -- Deprecated Call to NewID, refactored to call new version of NewID
  --!!    -- Vector: X(X'Left) to X(X'Right)
  --!!    impure function NewID (Name : String ; X : integer_vector ; ParentAlertLogID : AlertLogIDType; DoNotReport : Boolean) return ScoreboardIDArrayType is
  --!!    ------------------------------------------------------------
  --!!      variable ReportMode     : AlertLogReportModeType ;
  --!!    begin
  --!!      ReportMode := ENABLED when not DoNotReport else DISABLED ;
  --!!      return NewID(Name, X, ParentAlertLogID, ReportMode => ReportMode) ;
  --!!    end function NewID ;
  --!!
  --!!    ------------------------------------------------------------
  --!!    -- Deprecated Call to NewID, refactored to call new version of NewID
  --!!    -- Matrix: 1 to X, 1 to Y
  --!!    impure function NewID (Name : String ; X, Y : positive ; ParentAlertLogID : AlertLogIDType; DoNotReport : Boolean) return ScoreboardIdMatrixType is
  --!!    ------------------------------------------------------------
  --!!      variable ReportMode     : AlertLogReportModeType ;
  --!!    begin
  --!!      ReportMode := ENABLED when not DoNotReport else DISABLED ;
  --!!      return NewID(Name, X, Y, ParentAlertLogID, ReportMode => ReportMode) ;
  --!!    end function NewID ;
  --!!
  --!!    ------------------------------------------------------------
  --!!    -- Deprecated Call to NewID, refactored to call new version of NewID
  --!!    -- Matrix: X(X'Left) to X(X'Right), Y(Y'Left) to Y(Y'Right)
  --!!    impure function NewID (Name : String ; X, Y : integer_vector ; ParentAlertLogID : AlertLogIDType; DoNotReport : Boolean) return ScoreboardIdMatrixType is
  --!!    ------------------------------------------------------------
  --!!      variable ReportMode     : AlertLogReportModeType ;
  --!!    begin
  --!!      ReportMode := ENABLED when not DoNotReport else DISABLED ;
  --!!      return NewID(Name, X, Y, ParentAlertLogID, ReportMode => ReportMode) ;
  --!!    end function NewID ;

  end protected body ScoreBoardPType;

  shared variable ScoreboardStore : ScoreBoardPType;

  ------------------------------------------------------------
  -- Used by Scoreboard Store

  impure function NewID (
    Name          : String;
    ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
    ReportMode    : AlertLogReportModeType  := ENABLED;
    Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
    PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
  ) return ScoreboardIDType is

  ------------------------------------------------------------

  begin

    return ScoreboardStore.NewID(Name, ParentID, ReportMode, Search, PrintParent);

  end function NewID;

  ------------------------------------------------------------
  -- Vector: 1 to Size

  impure function NewID (
    Name          : String;
    Size          : positive;
    ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
    ReportMode    : AlertLogReportModeType  := ENABLED;
    Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
    PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
  ) return ScoreboardIDArrayType is

  ------------------------------------------------------------

  begin

    return ScoreboardStore.NewID(Name, Size, ParentID, ReportMode, Search, PrintParent);

  end function NewID;

  ------------------------------------------------------------
  -- Vector: X(X'Left) to X(X'Right)

  impure function NewID (
    Name          : String;
    X             : integer_vector;
    ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
    ReportMode    : AlertLogReportModeType  := ENABLED;
    Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
    PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
  ) return ScoreboardIDArrayType is

  ------------------------------------------------------------

  begin

    return ScoreboardStore.NewID(Name, X, ParentID, ReportMode, Search, PrintParent);

  end function NewID;

  ------------------------------------------------------------
  -- Matrix: 1 to X, 1 to Y

  impure function NewID (
    Name          : String;
    X          : positive;
    Y          : positive;
    ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
    ReportMode    : AlertLogReportModeType  := ENABLED;
    Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
    PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
  ) return ScoreboardIdMatrixType is

  ------------------------------------------------------------

  begin

    return ScoreboardStore.NewID(Name, X, Y, ParentID, ReportMode, Search, PrintParent);

  end function NewID;

  ------------------------------------------------------------
  -- Matrix: X(X'Left) to X(X'Right), Y(Y'Left) to Y(Y'Right)

  impure function NewID (
    Name          : String;
    X          : integer_vector;
    Y          : integer_vector;
    ParentID      : AlertLogIDType          := OSVVM_SCOREBOARD_ALERTLOG_ID;
    ReportMode    : AlertLogReportModeType  := ENABLED;
    Search        : NameSearchType          := NAME_AND_PARENT_ELSE_PRIVATE;
    PrintParent   : AlertLogPrintParentType := PRINT_NAME_AND_PARENT
  ) return ScoreboardIdMatrixType is

  ------------------------------------------------------------

  begin

    return ScoreboardStore.NewID(Name, X, Y, ParentID, ReportMode, Search, PrintParent);

  end function NewID;

  ------------------------------------------------------------
  -- Push items into the scoreboard/FIFO

  ------------------------------------------------------------
  -- Simple Scoreboard, no tag

  procedure Push (
    ------------------------------------------------------------
    constant ID   : in  ScoreboardIDType;
    constant Item : in  ExpectedType
  ) is
  begin

    ScoreboardStore.Push(ID.ID, Item);

  end procedure Push;

  -- Simple Tagged Scoreboard

  procedure Push (
    constant ID   : in  ScoreboardIDType;
    constant Tag  : in  string;
    constant Item : in  ExpectedType
  ) is
  begin

    ScoreboardStore.Push(ID.ID, Tag, Item);

  end procedure Push;

  ------------------------------------------------------------
  -- Check received item with item in the scoreboard/FIFO

  -- Simple Scoreboard, no tag

  procedure Check (
    constant ID         : in  ScoreboardIDType;
    constant ActualData : in ActualType
  ) is
  begin

    ScoreboardStore.Check(ID.ID, ActualData);

  end procedure Check;

  -- Simple Tagged Scoreboard

  procedure Check (
    constant ID         : in  ScoreboardIDType;
    constant Tag        : in  string;
    constant ActualData : in  ActualType
  ) is
  begin

    ScoreboardStore.Check(ID.ID, Tag, ActualData);

  end procedure Check;

  -- Simple Scoreboard, no tag

  impure function Check (
    constant ID           : in  ScoreboardIDType;
    constant ActualData   : in ActualType
  ) return boolean is
  begin

    return ScoreboardStore.Check(ID.ID, ActualData);

  end function Check;

  -- Simple Tagged Scoreboard

  impure function Check (
    constant ID           : in  ScoreboardIDType;
    constant Tag          : in  string;
    constant ActualData   : in  ActualType
  ) return boolean is
  begin

    return ScoreboardStore.Check(ID.ID, Tag, ActualData);

  end function Check;

  -------------
  ----------------------------------------------
  -- Simple Scoreboard, no tag

  procedure CheckExpected (
    constant ID           : in  ScoreboardIDType;
    constant ExpectedData : in  ActualType
  ) is

    variable passed : boolean;

  begin

    passed := ScoreboardStore.CheckExpected(ID.ID, "", ExpectedData);

  end procedure CheckExpected;

  -- Simple Tagged Scoreboard

  procedure CheckExpected (
    constant ID           : in  ScoreboardIDType;
    constant Tag          : in  string;
    constant ExpectedData : in  ActualType
  ) is

    variable passed : boolean;

  begin

    passed := ScoreboardStore.CheckExpected(ID.ID, Tag, ExpectedData);

  end procedure CheckExpected;

  -- Simple Scoreboard, no tag

  impure function CheckExpected (
    constant ID           : in  ScoreboardIDType;
    constant ExpectedData : in  ActualType
  ) return boolean is
  begin

    return ScoreboardStore.CheckExpected(ID.ID, "", ExpectedData);

  end function CheckExpected;

  -- Simple Tagged Scoreboard

  impure function CheckExpected (
    constant ID           : in  ScoreboardIDType;
    constant Tag          : in  string;
    constant ExpectedData : in  ActualType
  ) return boolean is
  begin

    return ScoreboardStore.CheckExpected(ID.ID, Tag, ExpectedData);

  end function CheckExpected;

  ------------------------------------------------------------
  -- Pop the top item (FIFO) from the scoreboard/FIFO

  -- Simple Scoreboard, no tag

  procedure Pop (
    constant ID   : in  ScoreboardIDType;
    variable Item : out  ExpectedType
  ) is
  begin

    ScoreboardStore.Pop(ID.ID, Item);

  end procedure Pop;

  -- Simple Tagged Scoreboard

  procedure Pop (
    constant ID   : in  ScoreboardIDType;
    constant Tag  : in  string;
    variable Item : out  ExpectedType
  ) is
  begin

    ScoreboardStore.Pop(ID.ID, Tag, Item);

  end procedure Pop;

  ------------------------------------------------------------
  -- Pop the top item (FIFO) from the scoreboard/FIFO
  -- Caution:  this did not work in older simulators (@2013)

  -- Simple Scoreboard, no tag

  impure function Pop (
    constant ID     : in  ScoreboardIDType
  ) return ExpectedType is
  begin

    return ScoreboardStore.Pop(ID.ID);

  end function Pop;

  -- Simple Tagged Scoreboard

  impure function Pop (
    constant ID     : in  ScoreboardIDType;
    constant Tag    : in  string
  ) return ExpectedType is
  begin

    return ScoreboardStore.Pop(ID.ID, Tag);

  end function Pop;

  ------------------------------------------------------------
  -- Peek at the top item (FIFO) from the scoreboard/FIFO

  -- Simple Tagged Scoreboard

  procedure Peek (
    constant ID   : in  ScoreboardIDType;
    constant Tag  : in  string;
    variable Item : out ExpectedType
  ) is
  begin

    ScoreboardStore.Peek(ID.ID, Tag, Item);

  end procedure Peek;

  -- Simple Scoreboard, no tag

  procedure Peek (
    constant ID   : in  ScoreboardIDType;
    variable Item : out  ExpectedType
  ) is
  begin

    ScoreboardStore.Peek(ID.ID, Item);

  end procedure Peek;

  ------------------------------------------------------------
  -- Peek at the top item (FIFO) from the scoreboard/FIFO
  -- Caution:  this did not work in older simulators (@2013)

  -- Tagged Scoreboards

  impure function Peek (
    constant ID     : in  ScoreboardIDType;
    constant Tag    : in  string
  ) return ExpectedType is
  begin

    --      return ScoreboardStore.Peek(Tag) ;
    --    log("Issues compiling return later");
    return ScoreboardStore.Peek(Index => ID.ID, Tag => Tag);

  end function Peek;

  -- Simple Scoreboard

  impure function Peek (
    constant ID     : in  ScoreboardIDType
  ) return ExpectedType is
  begin

    return ScoreboardStore.Peek(Index => ID.ID);

  end function Peek;

  ------------------------------------------------------------
  -- ScoreboardEmpty - check to see if scoreboard is empty
  -- Simple

  impure function ScoreboardEmpty (
    constant ID     : in  ScoreboardIDType
  ) return boolean is
  begin

    return ScoreboardStore.Empty(ID.ID);

  end function ScoreboardEmpty;

  -- Tagged

  impure function ScoreboardEmpty (
    constant ID     : in  ScoreboardIDType;
    constant Tag    : in  string
  ) return boolean is
  begin

    return ScoreboardStore.Empty(ID.ID, Tag);

  end function ScoreboardEmpty;

  impure function Empty (
    constant ID     : in  ScoreboardIDType
  ) return boolean is
  begin

    return ScoreboardStore.Empty(ID.ID);

  end function Empty;

  -- Tagged

  impure function Empty (
    constant ID     : in  ScoreboardIDType;
    constant Tag    : in  string
  ) return boolean is
  begin

    return ScoreboardStore.Empty(ID.ID, Tag);

  end function Empty;

  --!!  ------------------------------------------------------------
  --!!  -- SetAlertLogID - associate an AlertLogID with a scoreboard to allow integrated error reporting
  --!!  procedure SetAlertLogID(
  --!!    constant ID              : in  ScoreboardIDType ;
  --!!    constant Name            : in  string ;
  --!!    constant ParentID        : in  AlertLogIDType := OSVVM_SCOREBOARD_ALERTLOG_ID ;
  --!!    constant CreateHierarchy : in  Boolean := TRUE ;
  --!!    constant DoNotReport     : in  Boolean := FALSE
  --!!  ) is
  --!!  begin
  --!!    ScoreboardStore.SetAlertLogID(ID.ID, Name, ParentID, CreateHierarchy, DoNotReport) ;
  --!!  end procedure SetAlertLogID ;
  --!!
  --!!  -- Use when an AlertLogID is used by multiple items (Model or other Scoreboards).  See also AlertLogPkg.GetAlertLogID
  --!!  procedure SetAlertLogID (
  --!!    constant ID     : in  ScoreboardIDType ;
  --!!    constant A      : AlertLogIDType
  --!!  ) is
  --!!  begin
  --!!    ScoreboardStore.SetAlertLogID(ID.ID, A) ;
  --!!  end procedure SetAlertLogID ;

  impure function GetAlertLogID (
    constant ID     : in  ScoreboardIDType
  ) return AlertLogIDType is
  begin

    return ScoreboardStore.GetAlertLogID(ID.ID);

  end function GetAlertLogID;

  ------------------------------------------------------------
  -- Scoreboard Introspection

  -- Number of items put into scoreboard

  impure function GetItemCount (
    constant ID     : in  ScoreboardIDType
  ) return integer is
  begin

    return ScoreboardStore.GetItemCount(ID.ID);

  end function GetItemCount;

  impure function GetPushCount (
    constant ID     : in  ScoreboardIDType
  ) return integer is
  begin

    return ScoreboardStore.GetPushCount(ID.ID);

  end function GetPushCount;

  -- Number of items removed from scoreboard by pop or check

  impure function GetPopCount (
    constant ID     : in  ScoreboardIDType
  ) return integer is
  begin

    return ScoreboardStore.GetPopCount(ID.ID);

  end function GetPopCount;

  -- Number of items currently in the scoreboard (= PushCount - PopCount - DropCount)

  impure function GetFifoCount (
    constant ID     : in  ScoreboardIDType
  ) return integer is
  begin

    return ScoreboardStore.GetFifoCount(ID.ID);

  end function GetFifoCount;

  -- Number of items checked by scoreboard

  impure function GetCheckCount (
    constant ID     : in  ScoreboardIDType
  ) return integer is
  begin

    return ScoreboardStore.GetCheckCount(ID.ID);

  end function GetCheckCount;

  -- Number of items dropped by scoreboard.  See Find/Flush

  impure function GetDropCount (
    constant ID     : in  ScoreboardIDType
  ) return integer is
  begin

    return ScoreboardStore.GetDropCount(ID.ID);

  end function GetDropCount;

  ------------------------------------------------------------
  -- Find - Returns the ItemNumber for a value and tag (if applicable) in a scoreboard.
  -- Find returns integer'left if no match found
  -- Also See Flush.  Flush will drop items up through the ItemNumber

  -- Simple Scoreboard

  impure function Find (
    constant ID          : in  ScoreboardIDType;
    constant ActualData  : in  ActualType
  ) return integer is
  begin

    return ScoreboardStore.Find(ID.ID, ActualData);

  end function Find;

  -- Tagged Scoreboard

  impure function Find (
    constant ID          : in  ScoreboardIDType;
    constant Tag         : in  string;
    constant ActualData  : in  ActualType
  ) return integer is
  begin

    return ScoreboardStore.Find(ID.ID, Tag, ActualData);

  end function Find;

  ------------------------------------------------------------
  -- Flush - Remove elements in the scoreboard upto and including the one with ItemNumber
  -- See Find to identify an ItemNumber of a particular value and tag (if applicable)

  -- Simple Scoreboards

  procedure Flush (
    constant ID         :  in  ScoreboardIDType;
    constant ItemNumber :  in  integer
  ) is
  begin

    ScoreboardStore.Flush(ID.ID, ItemNumber);

  end procedure Flush;

  -- Tagged Scoreboards - only removes items that also match the tag

  procedure Flush (
    constant ID         :  in  ScoreboardIDType;
    constant Tag        :  in  string;
    constant ItemNumber :  in  integer
  ) is
  begin

    ScoreboardStore.Flush(ID.ID, Tag, ItemNumber);

  end procedure Flush;

  ------------------------------------------------------------
  -- Scoreboard YAML Reports

  impure function GotScoreboards return boolean is
  begin

    return ScoreboardStore.GotScoreboards;

  end function GotScoreboards;

  ------------------------------------------------------------

  procedure WriteScoreboardYaml (
    FileName : string         := "";
    OpenKind : File_Open_Kind := WRITE_MODE
  ) is
  begin

    ScoreboardStore.WriteScoreboardYaml(FileName, OpenKind);

  end procedure WriteScoreboardYaml;

  ------------------------------------------------------------
  -- Generally these are not required.  When a simulation ends and
  -- another simulation is started, a simulator will release all allocated items.

  procedure Deallocate (
    constant ID : in  ScoreboardIDType
  ) is
  begin

    ScoreboardStore.Deallocate;

  end procedure Deallocate;

  procedure Initialize (
    constant ID : in  ScoreboardIDType
  ) is
  begin

    ScoreboardStore.Initialize;

  end procedure Initialize;

  ------------------------------------------------------------
  -- Get error count
  -- Deprecated, replaced by usage of Alerts
  -- AlertFLow:      Instead use AlertLogPkg.ReportAlerts or AlertLogPkg.GetAlertCount
  -- Not AlertFlow:  use GetErrorCount to get total error count

  -- Scoreboards, with or without tag

  impure function GetErrorCount (
    constant ID     : in  ScoreboardIDType
  ) return integer is
  begin

    return GetAlertCount(ScoreboardStore.GetAlertLogID(ID.ID));

  end function GetErrorCount;

  ------------------------------------------------------------

  procedure CheckFinish (
    ------------------------------------------------------------
    ID               : ScoreboardIDType;
    FinishCheckCount : integer;
    FinishEmpty      : boolean
  ) is
  begin

    ScoreboardStore.CheckFinish(ID.ID, FinishCheckCount, FinishEmpty);

  end procedure CheckFinish;

  ------------------------------------------------------------
  -- SetReportMode
  -- Not AlertFlow
  --     REPORT_ALL:     Replaced by AlertLogPkg.SetLogEnable(PASSED, TRUE)
  --     REPORT_ERROR:   Replaced by AlertLogPkg.SetLogEnable(PASSED, FALSE)
  --     REPORT_NONE:    Deprecated, do not use.
  -- AlertFlow:
  --     REPORT_ALL:     Replaced by AlertLogPkg.SetLogEnable(AlertLogID, PASSED, TRUE)
  --     REPORT_ERROR:   Replaced by AlertLogPkg.SetLogEnable(AlertLogID, PASSED, FALSE)
  --     REPORT_NONE:    Replaced by AlertLogPkg.SetAlertEnable(AlertLogID, ERROR, FALSE)

  procedure SetReportMode (
    constant ID           : in  ScoreboardIDType;
    constant ReportModeIn : in  ScoreboardReportType
  ) is
  begin

    --    ScoreboardStore.SetReportMode(ID.ID, ReportModeIn) ;
    ScoreboardStore.SetReportMode(ReportModeIn);

  end procedure SetReportMode;

  impure function GetReportMode (
    constant ID           : in  ScoreboardIDType
  ) return ScoreboardReportType is
  begin

    --    return ScoreboardStore.GetReportMode(ID.ID) ;
    return ScoreboardStore.GetReportMode;

  end function GetReportMode;

  --==========================================================
  --!! Deprecated Subprograms
  --==========================================================

  ------------------------------------------------------------
  -- Deprecated interface to NewID

  impure function NewID (
    Name : String;
    ParentAlertLogID : AlertLogIDType;
    DoNotReport : Boolean
  ) return ScoreboardIDType is

    ------------------------------------------------------------
    variable report_mode : AlertLogReportModeType;

  begin

    report_mode := ENABLED when not DoNotReport else DISABLED;
    return ScoreboardStore.NewID(Name, ParentAlertLogID, ReportMode => report_mode);

  end function NewID;

  ------------------------------------------------------------
  -- Vector: 1 to Size

  impure function NewID (
    Name : String;
    Size : positive;
    ParentAlertLogID : AlertLogIDType;
    DoNotReport : Boolean
  ) return ScoreboardIDArrayType is

    ------------------------------------------------------------
    variable report_mode : AlertLogReportModeType;

  begin

    report_mode := ENABLED when not DoNotReport else DISABLED;
    return ScoreboardStore.NewID(Name, Size, ParentAlertLogID, ReportMode => report_mode);

  end function NewID;

  ------------------------------------------------------------
  -- Vector: X(X'Left) to X(X'Right)

  impure function NewID (
    Name : String;
    X : integer_vector;
    ParentAlertLogID : AlertLogIDType;
    DoNotReport : Boolean
  ) return ScoreboardIDArrayType is

    ------------------------------------------------------------
    variable report_mode : AlertLogReportModeType;

  begin

    report_mode := ENABLED when not DoNotReport else DISABLED;
    return ScoreboardStore.NewID(Name, X, ParentAlertLogID, ReportMode => report_mode);

  end function NewID;

  ------------------------------------------------------------
  -- Matrix: 1 to X, 1 to Y

  impure function NewID (
    Name : String;
    X : positive;
    Y : positive;
    ParentAlertLogID : AlertLogIDType;
    DoNotReport : Boolean
  ) return ScoreboardIdMatrixType is

    ------------------------------------------------------------
    variable report_mode : AlertLogReportModeType;

  begin

    report_mode := ENABLED when not DoNotReport else DISABLED;
    return ScoreboardStore.NewID(Name, X, Y, ParentAlertLogID, ReportMode => report_mode);

  end function NewID;

  ------------------------------------------------------------
  -- Matrix: X(X'Left) to X(X'Right), Y(Y'Left) to Y(Y'Right)

  impure function NewID (
    Name : String;
    X : integer_vector;
    Y : integer_vector;
    ParentAlertLogID : AlertLogIDType;
    DoNotReport : Boolean
  ) return ScoreboardIdMatrixType is

    ------------------------------------------------------------
    variable report_mode : AlertLogReportModeType;

  begin

    report_mode := ENABLED when not DoNotReport else DISABLED;
    return ScoreboardStore.NewID(Name, X, Y, ParentAlertLogID, ReportMode => report_mode);

  end function NewID;

end ScoreBoardPkg_slv;
