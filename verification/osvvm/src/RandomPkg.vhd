--
  --  File Name :         RandomPkg.vhd
  --  Design Unit Name :  RandomPkg
  --  Revision :          STANDARD VERSION
  --
  --  Maintainer :        Jim Lewis      email :  jim@synthworks.com
  --  Contributor(s) :
  --     Jim Lewis      email:  jim@synthworks.com
  --     Lars Asplund   email:  lars.anders.asplund@gmail.com - RandBool, RandSl, RandBit, DistBool, DistSl, DistBit
  --     *
  --
  --   * In writing procedures normal, poisson, the following sources were referenced :
  --     Wikipedia
  --     package rnd2 written by John Breen and Ken Christensen
  --     package RNG written by Gnanasekaran Swaminathan
  --
  --
  --  Description :
  --    RandomPType, a protected type, defined to hold randomization RandomSeeds and
  --    function methods to facilitate randomization with uniform and weighted
  --    distributions
  --
  --  Developed for :
  --        SynthWorks Design Inc.
  --        VHDL Training Classes
  --        11898 SW 128th Ave.  Tigard, Or  97223
  --        http ://www.SynthWorks.com
  --
  --  Revision History :
  --    Date       Version    Description
  --    06/2021    2021.06    Updated InitSeed, moved shared stuff to RandomBasePkg
  --    08/2020    2020.08    RandBool, RandSl, RandBit, DistBool, DistSl, DistBit (from Lars)
  --    01/2020    2020.01    Updated Licenses to Apache
  --    11/2016    2016.11    No changes.  Updated release numbers to make documentation and
  --                          package have consistent release identifiers.
  --    5/2015     2015.06    Revised Alerts to Alert(OSVVM_ALERTLOG_ID, ...) ;
  --    1/2015     2015.01    Changed Assert/Report to Alert
  --    1/2014     2014.01    Added RandTime, RandReal(set), RandIntV, RandRealV, RandTimeV
  --                          Made sort, revsort from SortListPkg_int visible via aliases
  --    5/2013     2013.05    Big vector randomization added overloading RandUnsigned, RandSlv, and RandSigned
  --                          Added NULL_RANGE_TYPE to minimize null range warnings
  --    5/2013     -          Removed extra variable declaration in functions RandInt and RandReal
  --    04/2013    2013.04    Changed DistInt.  Return array indices now match input
  --                          Better Min, Max error handling in Uniform, FavorBig, FavorSmall, Normal, Poisson
  --    06/2012    2.2        Removed '_' in the name of subprograms FavorBig and FavorSmall
  --    07/2011    2.1        Bug fix to convenience functions for slv, unsigned, and signed.
  --    03/2011    2.0        Major clean-up. Moved RandomParmType and control to here
  --    06/2010    1.2        Added Normal and Poisson distributions
  --    02/2009 :  1.0        First Public Released Version
  --    02/25/2009 1.1        Replaced reference to std_2008 with a reference to
  --                          ieee_proposed.standard_additions.all ;
  --                          Numerous revisions for SynthWorks' Advanced VHDL Testbenches and Verification
  --    12/2006 :  0.1        Initial revision
  --
  --  This file is part of OSVVM.
  --
  --  Copyright (c) 2006 - 2021 by SynthWorks Design Inc.
  --  Copyright (C) 2021 by OSVVM Authors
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
  use work.RandomBasePkg.all;
  use work.SortListPkg_int.all;
  use std.textio.all;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use ieee.numeric_std_unsigned.all;
  use ieee.math_real.all;

-- VHDL-2008 supplies the standard additions that older environments imported from ieee_proposed.

-- Provide protected random generators and distribution controls.
package RandomPkg is

  -- make things from SortListPkg_int visible
  --  alias sort    is work.SortListPkg_int.sort   [integer_vector return integer_vector] ;
  --  alias revsort is work.SortListPkg_int.revsort[integer_vector return integer_vector] ;

  -- Supports DistValInt functionality

  type DistRecType is record
    Value  : integer;
    Weight : integer;
  end record;

  type DistType is array (natural range <>) of DistRecType;

  -- Weight vectors not indexed by integers

  type NaturalVBoolType is array (boolean range <>) of natural;

  type NaturalVSlType is array (std_logic range <>) of natural;

  type NaturalVBitType is array (bit range <>) of natural;

  --- ///////////////////////////////////////////////////////////////////////////
  --- ///////////////////////////////////////////////////////////////////////////
  ---
  ---  RandomPType
  ---
  --- ///////////////////////////////////////////////////////////////////////////
  --- ///////////////////////////////////////////////////////////////////////////

  type RandomPType is protected

    --- ///////////////////////////////////////////////////////////////////////////
    ---
    --- Parameter Settings
    ---
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------
    --  Seed Manipulation
    ------------------------------------------------------------
    -- Known ambiguity between InitSeed with string and integer_vector
    -- Recommendation, use :  RV.InitSeed(RV'instance_path) ;
    -- For integer_vector use either : RV.InitSeed(IV => (1,5)) ;
    --   or : RV.InitSeed(integer_vector'(1,5)) ;
    -- Initialize Seeds

    procedure InitSeed (
      S                 : string;
      UseNewSeedMethods : boolean := FALSE
    );

    procedure InitSeed (
      I                 : integer;
      UseNewSeedMethods : boolean := FALSE
    );

    procedure InitSeed (
      T                 : time;
      UseNewSeedMethods : boolean := TRUE
    );

    procedure InitSeed (
      IV                : integer_vector;
      UseNewSeedMethods : boolean := FALSE
    );
    -- Save and restore seed values

    procedure SetSeed (RandomSeedIn : RandomSeedType);

    impure function GetSeed return RandomSeedType;

    procedure SeedRandom (RandomSeedIn : RandomSeedType);

    impure function SeedRandom return RandomSeedType;
    -- alias SeedRandom is SetSeed [RandomSeedType] ;
    -- alias SeedRandom is GetSeed [return RandomSeedType] ;

    ------------------------------------------------------------
    --  Setting Randomization Parameters
    ------------------------------------------------------------

    procedure SetRandomParm (RandomParmIn : RandomParmType);

    procedure SetRandomParm (
      Distribution : RandomDistType;
      Mean         : Real := 0.0;
      Deviation    : Real := 0.0
    );

    impure function GetRandomParm return RandomParmType;

    impure function GetRandomParm return RandomDistType;
    -- For compatibility with previous version - replace with alias

    procedure SetRandomMode (RandomDistIn : RandomDistType);
    -- alias SetRandomMode is SetRandomParm [RandomDistType, Real, Real] ;

    --- ///////////////////////////////////////////////////////////////////////////
    ---
    --- Base Randomization Distributions
    ---
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------
    --
    -- Uniform
    -- Generate a random number with a Uniform distribution
    --
    ------------------------------------------------------------

    impure function Uniform (
      Min : in real;
      Max : in real
    ) return real;

    impure function Uniform (
      Min : integer;
      Max : integer
    ) return integer;

    impure function Uniform (
      Min : integer;
      Max : integer;
      Exclude : integer_vector
    ) return integer;

    ------------------------------------------------------------
    --
    -- FavorSmall
    --   Generate random numbers with a greater number of small
    --   values than large values
    --
    ------------------------------------------------------------

    impure function FavorSmall (
      Min : real;
      Max : real
    ) return real;

    impure function FavorSmall (
      Min : integer;
      Max : integer
    ) return integer;

    impure function FavorSmall (
      Min : integer;
      Max : integer;
      Exclude : integer_vector
    ) return integer;

    ------------------------------------------------------------
    --
    -- FavorBig
    --   Generate random numbers with a greater number of large
    --   values than small values
    --
    ------------------------------------------------------------

    impure function FavorBig (
      Min : real;
      Max : real
    ) return real;

    impure function FavorBig (
      Min : integer;
      Max : integer
    ) return integer;

    impure function FavorBig (
      Min : integer;
      Max : integer;
      Exclude : integer_vector
    ) return integer;

    -----------------------------------------------------------------
    --
    -- Normal
    --   Generate a random number with a normal distribution
    --   Uses Box Muller, per Wikipedia
    --
    ------------------------------------------------------------

    impure function Normal (
      Mean : real;
      StdDeviation : real
    ) return real;

    impure function Normal (
      Mean : real;
      StdDeviation : real;
      Min : real;
      Max : real
    ) return real;

    impure function Normal (
      Mean          : real;
      StdDeviation  : real;
      Min           : integer;
      Max           : integer;
      Exclude       : integer_vector := NULL_INTV
    ) return integer;

    -----------------------------------------------------------------
    -- Poisson
    --   Generate a random number with a poisson distribution
    --   Discrete distribution = only generates integral values
    --   Uses knuth method, per Wikipedia
    --
    ------------------------------------------------------------

    impure function Poisson (Mean : real) return real;

    impure function Poisson (
      Mean : real;
      Min : real;
      Max : real
    ) return real;

    impure function Poisson (
      Mean          : real;
      Min           : integer;
      Max           : integer;
      Exclude       : integer_vector := NULL_INTV
    ) return integer;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Randomization with range.
    --    Uses internal settings of RandomParm to deterimine distribution.
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function RandInt (
      Min : integer;
      Max : integer
    ) return integer;

    impure function RandReal (
      Min : Real;
      Max : Real
    ) return real;

    impure function RandTime (
      Min : time;
      Max : time;
      Unit : time := ns
    ) return time;

    impure function RandSlv (
      Min : natural;
      Max : natural;
      Size : natural
    ) return std_logic_vector;

    impure function RandUnsigned (
      Min : natural;
      Max : natural;
      Size : natural
    ) return Unsigned;

    impure function RandSigned (
      Min : integer;
      Max : integer;
      Size   : natural
    ) return Signed;

    impure function RandIntV (
      Min : integer;
      Max : integer;
      Size   : natural
    ) return integer_vector;

    impure function RandIntV (
      Min : integer;
      Max : integer;
      Unique : natural;
      Size : natural
    ) return integer_vector;

    impure function RandRealV (
      Min : real;
      Max : real;
      Size   : natural
    ) return real_vector;

    impure function RandTimeV (
      Min : time;
      Max : time;
      Size   : natural;
      Unit : time := ns
    ) return time_vector;

    impure function RandTimeV (
      Min : time;
      Max : time;
      Unique : natural;
      Size : natural;
      Unit : time := ns
    ) return time_vector;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Randomization with range and exclude vector.
    --    Uses internal settings of RandomParm to deterimine distribution.
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function RandInt (
      Min : integer;
      Max : integer;
      Exclude : integer_vector
    ) return integer;

    impure function RandTime (
      Min : time;
      Max : time;
      Exclude : time_vector;
      Unit   : time := ns
    ) return time;

    impure function RandSlv (
      Min : natural;
      Max : natural;
      Exclude : integer_vector;
      Size   : natural
    ) return std_logic_vector;

    impure function RandUnsigned (
      Min : natural;
      Max : natural;
      Exclude : integer_vector;
      Size   : natural
    ) return Unsigned;

    impure function RandSigned (
      Min : integer;
      Max : integer;
      Exclude : integer_vector;
      Size   : natural
    ) return Signed;

    impure function RandIntV (
      Min : integer;
      Max : integer;
      Exclude : integer_vector;
      Size   : natural
    ) return integer_vector;

    impure function RandIntV (
      Min : integer;
      Max : integer;
      Exclude : integer_vector;
      Unique : natural;
      Size : natural
    ) return integer_vector;

    impure function RandTimeV (
      Min : time;
      Max : time;
      Exclude : time_vector;
      Size   : natural;
      Unit : in time := ns
    ) return time_vector;

    impure function RandTimeV (
      Min : time;
      Max : time;
      Exclude : time_vector;
      Unique : natural;
      Size : natural;
      Unit : in time := ns
    ) return time_vector;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Randomly select a value within a set of values
    --    Uses internal settings of RandomParm to deterimine distribution.
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function RandInt (A : integer_vector) return integer;

    impure function RandReal (A : real_vector) return real;

    impure function RandTime (A : time_vector) return time;

    impure function RandSlv (
      A : integer_vector;
      Size : natural
    ) return std_logic_vector;

    impure function RandUnsigned (
      A : integer_vector;
      Size : natural
    ) return Unsigned;

    impure function RandSigned (
      A : integer_vector;
      Size : natural
    ) return Signed;

    impure function RandIntV (
      A : integer_vector;
      Size : natural
    ) return integer_vector;

    impure function RandIntV (
      A : integer_vector;
      Unique : natural;
      Size : natural
    ) return integer_vector;

    impure function RandRealV (
      A : real_vector;
      Size   : natural
    ) return real_vector;

    impure function RandRealV (
      A : real_vector;
      Unique : natural;
      Size : natural
    ) return real_vector;

    impure function RandTimeV (
      A : time_vector;
      Size   : natural
    ) return time_vector;

    impure function RandTimeV (
      A : time_vector;
      Unique : natural;
      Size : natural
    ) return time_vector;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Randomly select a value within a set of values with exclude values (so can skip last or last n)
    --    Uses internal settings of RandomParm to deterimine distribution.
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function RandInt (
      A : integer_vector;
      Exclude : integer_vector
    ) return integer;

    impure function RandReal (
      A : real_vector;
      Exclude : real_vector
    ) return real;

    impure function RandTime (
      A : time_vector;
      Exclude : time_vector
    ) return time;

    impure function RandSlv (
      A : integer_vector;
      Exclude : integer_vector;
      Size : natural
    ) return std_logic_vector;

    impure function RandUnsigned (
      A : integer_vector;
      Exclude : integer_vector;
      Size : natural
    ) return Unsigned;

    impure function RandSigned (
      A : integer_vector;
      Exclude : integer_vector;
      Size : natural
    ) return Signed;

    impure function RandIntV (
      A : integer_vector;
      Exclude : integer_vector;
      Size : natural
    ) return integer_vector;

    impure function RandIntV (
      A : integer_vector;
      Exclude : integer_vector;
      Unique : natural;
      Size : natural
    ) return integer_vector;

    impure function RandRealV (
      A : real_vector;
      Exclude : real_vector;
      Size : natural
    ) return real_vector;

    impure function RandRealV (
      A : real_vector;
      Exclude : real_vector;
      Unique : natural;
      Size : natural
    ) return real_vector;

    impure function RandTimeV (
      A : time_vector;
      Exclude : time_vector;
      Size : natural
    ) return time_vector;

    impure function RandTimeV (
      A : time_vector;
      Exclude : time_vector;
      Unique : natural;
      Size : natural
    ) return time_vector;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Basic Discrete Distributions
    --    Randomly select between 0 and N-1 based on the specified weight.
    --    where N = number values in weight array
    --    Always uses Uniform
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function DistInt (Weight : integer_vector) return integer;

    impure function DistSlv (
      Weight : integer_vector;
      Size  : natural
    ) return std_logic_vector;

    impure function DistUnsigned (
      Weight : integer_vector;
      Size  : natural
    ) return unsigned;

    impure function DistSigned (
      Weight : integer_vector;
      Size  : natural
    ) return signed;

    impure function DistBool (Weight : NaturalVBoolType) return boolean;

    impure function DistSl (Weight : NaturalVSlType) return std_logic;

    impure function DistBit (Weight : NaturalVBitType) return bit;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Basic Distributions with exclude values (so can skip last or last n)
    --    Always uses Uniform via DistInt
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function DistInt (
      Weight : integer_vector;
      Exclude : integer_vector
    ) return integer;

    impure function DistSlv (
      Weight : integer_vector;
      Exclude : integer_vector;
      Size  : natural
    ) return std_logic_vector;

    impure function DistUnsigned (
      Weight : integer_vector;
      Exclude : integer_vector;
      Size  : natural
    ) return unsigned;

    impure function DistSigned (
      Weight : integer_vector;
      Exclude : integer_vector;
      Size  : natural
    ) return signed;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Distribution for sparse values
    --    Specify weight and value
    --    Always uses Uniform via DistInt
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function DistValInt (A : DistType) return integer;

    impure function DistValSlv (
      A : DistType;
      Size  : natural
    ) return std_logic_vector;

    impure function DistValUnsigned (
      A : DistType;
      Size  : natural
    ) return unsigned;

    impure function DistValSigned (
      A : DistType;
      Size  : natural
    ) return signed;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Distribution for sparse values with exclude values (so can skip last or last n)
    --    Specify weight and value
    --    Always uses Uniform via DistInt
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function DistValInt (
      A : DistType;
      Exclude : integer_vector
    ) return integer;

    impure function DistValSlv (
      A : DistType;
      Exclude : integer_vector;
      Size  : natural
    ) return std_logic_vector;

    impure function DistValUnsigned (
      A : DistType;
      Exclude : integer_vector;
      Size  : natural
    ) return unsigned;

    impure function DistValSigned (
      A : DistType;
      Exclude : integer_vector;
      Size  : natural
    ) return signed;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    -- Large vector handling.
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function RandUnsigned (Size : natural) return unsigned;

    impure function RandSlv (Size : natural) return std_logic_vector;

    impure function RandSigned (Size : natural) return signed;

    impure function RandUnsigned (Max : Unsigned) return unsigned;

    impure function RandSlv (Max : std_logic_vector) return std_logic_vector;

    impure function RandSigned (Max : signed) return signed;

    impure function RandUnsigned (
      Min : unsigned;
      Max : unsigned
    ) return unsigned;

    impure function RandSlv (
      Min : std_logic_vector;
      Max : std_logic_vector
    ) return std_logic_vector;

    impure function RandSigned (
      Min : signed;
      Max : signed
    ) return signed;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Convenience Functions.  Resolve into calls into the other functions
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function RandReal return real; -- 0.0 to 1.0

    impure function RandReal (Max : Real) return real; -- 0.0 to Max

    impure function RandInt (Max : integer) return integer;

    impure function RandSlv (
      Max : natural;
      Size : natural
    ) return std_logic_vector;

    impure function RandUnsigned (
      Max : natural;
      Size : natural
    ) return Unsigned;

    impure function RandSigned (
      Max : integer;
      Size : natural
    ) return Signed;

    impure function RandBool return boolean;

    impure function RandSl return std_logic;

    impure function RandBit return bit;

  end protected RandomPType;

end RandomPkg;

--- ///////////////////////////////////////////////////////////////////////////
--- ///////////////////////////////////////////////////////////////////////////
--- ///////////////////////////////////////////////////////////////////////////

-- Advance the generator state and map samples into the requested distribution.

package body RandomPkg is

  -----------------------------------------------------------------
  --  Local Randomization Support
  -----------------------------------------------------------------
  constant NULL_SLV : std_logic_vector(NULL_RANGE_TYPE) := (others => '0');
  constant NULL_UV  : unsigned (NULL_RANGE_TYPE)        := (others => '0');
  constant NULL_SV  : signed   (NULL_RANGE_TYPE)        := (others => '0');

  --- ///////////////////////////////////////////////////////////////////////////
  --- RandomPType Body
  --- ///////////////////////////////////////////////////////////////////////////

  type RandomPType is protected body

    variable random_seed : RandomSeedType := OldGenRandSeed(integer_vector'(1, 7));

    --- ///////////////////////////////////////////////////////////////////////////
    ---
    --- Base Call to Uniform.   Use this one rather than RandomBasePkg
    ---
    --- ///////////////////////////////////////////////////////////////////////////
    -----------------------------------------------------------------

    impure function Uniform return real is

      -----------------------------------------------------------------
      variable r_random : real;

    begin

      ieee.math_real.Uniform (random_seed(random_seed'left), random_seed(random_seed'right), r_random);
      return r_random;

    end function Uniform;

    --- ///////////////////////////////////////////////////////////////////////////
    ---
    --- Seed Manipulation
    ---
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    procedure InitSeed (
      S                 : string;
      UseNewSeedMethods : boolean := FALSE
    ) is

      ------------------------------------------------------------
      variable churn_seed : real;

    begin

      if UseNewSeedMethods then
        random_seed := GenRandSeed(S);
        Uniform(churn_seed, random_seed);
      else
        random_seed := OldGenRandSeed(S);
      end if;

    end procedure InitSeed;

    ------------------------------------------------------------

    procedure InitSeed (
      I                 : integer;
      UseNewSeedMethods : boolean := FALSE
    ) is

      ------------------------------------------------------------
      variable churn_seed : real;

    begin

      if UseNewSeedMethods then
        random_seed := GenRandSeed(I);
        Uniform(churn_seed, random_seed);
      else
        random_seed := OldGenRandSeed(I);
      end if;

    end procedure InitSeed;

    ------------------------------------------------------------

    procedure InitSeed (
      T                 : time;
      UseNewSeedMethods : boolean := TRUE
    ) is

      ------------------------------------------------------------
      variable churn_seed : real;

    begin

      -- Allow specification of UseNewSeedMethods
      -- but ignore it as this is a new method and will churn the seed.
      -- Let integer values roll over - is well supported, infact,
      -- math_real.uniform depends on it being supported.
      -- Also considered:
      --      RandomSeed := GenRandSeed((T REM (2**30 * std.env.resolution_limit))/std.env.resolution_limit) ;
      --      RandomSeed := GenRandSeed( (T - (T/2**30)*2**30) /std.env.resolution_limit) ;
      -- However, GHDL does not support REM and the calculation is not warrented.
      random_seed := GenRandSeed(T / std.env.resolution_limit);
      Uniform(churn_seed, random_seed);

    end procedure InitSeed;

    ------------------------------------------------------------

    procedure InitSeed (
      IV                : integer_vector;
      UseNewSeedMethods : boolean := FALSE
    ) is

      ------------------------------------------------------------
      variable churn_seed : real;

    begin

      if UseNewSeedMethods then
        random_seed := GenRandSeed(IV);
        Uniform(churn_seed, random_seed);
      else
        random_seed := OldGenRandSeed(IV);
      end if;

    end procedure InitSeed;

    ------------------------------------------------------------

    procedure SetSeed (RandomSeedIn : RandomSeedType) is

    ------------------------------------------------------------

    begin

      random_seed := RandomSeedIn;

    end procedure SetSeed;

    ------------------------------------------------------------

    procedure SeedRandom (RandomSeedIn : RandomSeedType) is

    ------------------------------------------------------------

    begin

      random_seed := RandomSeedIn;

    end procedure SeedRandom;

    ------------------------------------------------------------

    impure function GetSeed return RandomSeedType is

    ------------------------------------------------------------

    begin

      return random_seed;

    end function GetSeed;

    ------------------------------------------------------------

    impure function SeedRandom return RandomSeedType is

    ------------------------------------------------------------

    begin

      return random_seed;

    end function SeedRandom;

    --- ///////////////////////////////////////////////////////////////////////////
    ---
    ---   Setting Randomization Parameters
    ---
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------
    variable random_parm : RandomParmType; -- left most values ok for init

    ------------------------------------------------------------

    procedure SetRandomParm (RandomParmIn : RandomParmType) is

    ------------------------------------------------------------

    begin

      random_parm := RandomParmIn;

    end procedure SetRandomParm;

    ------------------------------------------------------------

    procedure SetRandomParm (
      ------------------------------------------------------------
      Distribution : RandomDistType;
      Mean         : Real := 0.0;
      Deviation    : Real := 0.0
    ) is
    begin

      random_parm := RandomParmType'(Distribution, Mean, Deviation);

    end procedure SetRandomParm;

    ------------------------------------------------------------

    impure function GetRandomParm return RandomParmType is

    ------------------------------------------------------------

    begin

      return random_parm;

    end function GetRandomParm;

    ------------------------------------------------------------

    impure function GetRandomParm return RandomDistType is

    ------------------------------------------------------------

    begin

      return random_parm.Distribution;

    end function GetRandomParm;

    ------------------------------------------------------------
    -- Deprecated.  For compatibility with previous version

    procedure SetRandomMode (RandomDistIn : RandomDistType) is

    ------------------------------------------------------------

    begin

      SetRandomParm(RandomDistIn);

    end procedure SetRandomMode;

    --- ///////////////////////////////////////////////////////////////////////////
    ---
    ---  Check ranges for Randomization and Generate FAILURE
    ---
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------
    -- PT Local

    impure function CheckMinMax (
      ------------------------------------------------------------
      constant Name  : in string;
      constant Min   : in real;
      constant Max   : in real
    ) return real is
    begin

      if Min > Max then
        Alert(OSVVM_RANDOM_ALERTLOG_ID,
              "RandomPkg." & Name &
              ": Min: " & to_string(Min, 2) &
              " >  Max: " & to_string(Max, 2),
              FAILURE);
        return Min;
      else
        return Max;
      end if;

    end function CheckMinMax;

    ------------------------------------------------------------
    -- PT Local

    impure function CheckMinMax (
      ------------------------------------------------------------
      constant Name  : in string;
      constant Min   : in integer;
      constant Max   : in integer
    ) return integer is
    begin

      if Min > Max then
        Alert(OSVVM_RANDOM_ALERTLOG_ID,
              "RandomPkg." & Name &
              ": Min: " & to_string(Min) &
              " >  Max: " & to_string(Max),
              FAILURE);
        return Min;
      else
        return Max;
      end if;

    end function CheckMinMax;

    ------------------------------------------------------------
    -- PT Local

    impure function CheckMinMax (
      ------------------------------------------------------------
      constant Name  : in string;
      constant Min   : in time;
      constant Max   : in time
    ) return time is
    begin

      if Min > Max then
        Alert(OSVVM_RANDOM_ALERTLOG_ID,
              "RandomPkg." & Name &
              ": Min: " & to_string(Min, ns) &
              " >  Max: " & to_string(Max, ns),
              FAILURE);
        return Min;
      else
        return Max;
      end if;

    end function CheckMinMax;

    --- ///////////////////////////////////////////////////////////////////////////
    ---
    --- Base Randomization Distributions
    ---
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------
    --
    -- Uniform
    -- Generate a random number with a Uniform distribution
    --
    ------------------------------------------------------------

    impure function LocalUniform (
      Min : in real;
      Max : in real
    ) return real is

    ------------------------------------------------------------

    begin

      return scale(Uniform, Min, Max);

    end function LocalUniform;

    ------------------------------------------------------------

    impure function Uniform (
      Min : in real;
      Max : in real
    ) return real is

      ------------------------------------------------------------
      constant CK_MAX      : real := CheckMinMax("Uniform", Min, Max);

    begin

      return LocalUniform(Min, CK_MAX);

    end function Uniform;

    ------------------------------------------------------------

    impure function LocalUniform (
      Min : integer;
      Max : integer
    ) return integer is

    ------------------------------------------------------------

    begin

      return scale(Uniform, Min, Max);

    end function LocalUniform;

    ------------------------------------------------------------

    impure function Uniform (
      Min : integer;
      Max : integer
    ) return integer is

      ------------------------------------------------------------
      constant CK_MAX      : integer := CheckMinMax("Uniform", Min, Max);

    begin

      return LocalUniform(Min, CK_MAX);

    end function Uniform;

    ------------------------------------------------------------

    impure function LocalUniform (
      Min : integer;
      Max : integer;
      Exclude : integer_vector
    ) return integer is

      ------------------------------------------------------------
      variable i_random_val  : integer;
      variable exclude_list : SortListPType;
      variable count       : integer;

    begin

      exclude_list.add(Exclude, Min, Max);
      count        := exclude_list.count;
      i_random_val := Uniform(Min, Max - count);
      -- adjust count, note iRandomVal changes while checking.
      for i in 1 to count loop

        exit when i_random_val < exclude_list.Get(i);
        i_random_val := i_random_val + 1;

      end loop;

      exclude_list.erase;
      return i_random_val;

    end function LocalUniform;

    ------------------------------------------------------------

    impure function Uniform (
      Min : integer;
      Max : integer;
      Exclude : integer_vector
    ) return integer is

      ------------------------------------------------------------
      constant CK_MAX : integer := CheckMinMax("Uniform", Min, Max);

    begin

      return LocalUniform (Min, Max, Exclude);

    end function Uniform;

    ------------------------------------------------------------
    --
    -- FavorSmall
    --   Generate random numbers with a greater number of small
    --   values than large values
    --
    ------------------------------------------------------------

    impure function FavorSmall (
      Min : real;
      Max : real
    ) return real is

      ------------------------------------------------------------
      constant CK_MAX      : real := CheckMinMax("FavorSmall", Min, Max);

    begin

      return scale(FavorSmall(Uniform), Min, CK_MAX); -- real

    end function FavorSmall;

    ------------------------------------------------------------

    impure function FavorSmall (
      Min : integer;
      Max : integer
    ) return integer is

      ------------------------------------------------------------
      constant CK_MAX      : integer := CheckMinMax("FavorSmall", Min, Max);

    begin

      return scale(FavorSmall(Uniform), Min, CK_MAX); -- integer

    end function FavorSmall;

    ------------------------------------------------------------

    impure function FavorSmall (
      Min : integer;
      Max : integer;
      Exclude : integer_vector
    ) return integer is

      ------------------------------------------------------------
      variable i_random_val  : integer;
      variable exclude_list : SortListPType;
      variable count       : integer;
      constant CK_MAX       : integer := CheckMinMax("FavorSmall", Min, Max);

    begin

      exclude_list.add(Exclude, Min, CK_MAX);
      count        := exclude_list.count;
      i_random_val := FavorSmall(Min, CK_MAX - count);
      -- adjust count, note iRandomVal changes while checking.
      for i in 1 to count loop

        exit when i_random_val < exclude_list.Get(i);
        i_random_val := i_random_val + 1;

      end loop;

      exclude_list.erase;
      return i_random_val;

    end function FavorSmall;

    ------------------------------------------------------------
    --
    -- FavorBig
    --   Generate random numbers with a greater number of large
    --   values than small values
    --
    ------------------------------------------------------------

    impure function FavorBig (
      Min : real;
      Max : real
    ) return real is

      ------------------------------------------------------------
      constant CK_MAX      : real := CheckMinMax("FavorBig", Min, Max);

    begin

      return scale(FavorBig(Uniform), Min, CK_MAX); -- real

    end function FavorBig;

    ------------------------------------------------------------

    impure function FavorBig (
      Min : integer;
      Max : integer
    ) return integer is

      ------------------------------------------------------------
      constant CK_MAX      : integer := CheckMinMax("FavorBig", Min, Max);

    begin

      return scale(FavorBig(Uniform), Min, CK_MAX); -- integer

    end function FavorBig;

    ------------------------------------------------------------

    impure function FavorBig (
      Min : integer;
      Max : integer;
      Exclude : integer_vector
    ) return integer is

      ------------------------------------------------------------
      variable i_random_val  : integer;
      variable exclude_list : SortListPType;
      variable count       : integer;
      constant CK_MAX       : integer := CheckMinMax("FavorBig", Min, Max);

    begin

      exclude_list.add(Exclude, Min, CK_MAX);
      count        := exclude_list.count;
      i_random_val := FavorBig(Min, CK_MAX - count);
      -- adjust count, note iRandomVal changes while checking.
      for i in 1 to count loop

        exit when i_random_val < exclude_list.Get(i);
        i_random_val := i_random_val + 1;

      end loop;

      exclude_list.erase;
      return i_random_val;

    end function FavorBig;

    -----------------------------------------------------------------
    --
    --  Normal
    --    Generate a random number with a normal distribution
    --
    --  Use Box Muller, per Wikipedia :
    --     http ://en.wikipedia.org/wiki/Box%E2%80%93Muller_transform
    --
    ------------------------------------------------------------

    impure function Normal (
      Mean : real;
      StdDeviation : real
    ) return real is

      ------------------------------------------------------------
      variable x01 : real;
      variable y01 : real;
      variable std_normal_dist : real; -- mean 0, variance 1

    begin

      -- add this check to set parameters?
      if StdDeviation < 0.0 then
        Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.Normal: Standard deviation must be >= 0.0", FAILURE);
        return -1.0;
      end if;

      -- Box Muller
      --      Uniform (x01, RandomSeed) ;
      --      Uniform (y01, RandomSeed) ;
      x01             := Uniform;
      y01             := Uniform;
      std_normal_dist := sqrt(-2.0 * log(x01)) * cos(math_2_pi * y01);

      -- Polar form rejected due to mean 50.0, std deviation = 5 resulted
      -- in a median of 49
      -- -- find two Uniform distributed values with range -1 to 1
      -- -- that satisify S = X **2 + Y**2 < 1.0
      -- loop
      -- Uniform (x01, RandomSeed) ;
      -- Uniform (y01, RandomSeed) ;
      -- x := 2.0 * x01 - 1.0 ; -- scale to -1 to 1
      -- y := 2.0 * y01 - 1.0 ;
      -- s := x*x + y*y ;
      -- exit when s < 1.0 and s > 0.0 ;
      -- end loop ;

      -- -- Calculate Standard Normal Distribution
      -- StdNormalDist := x * sqrt((-2.0 * log(s)) / s) ;

      -- Convert to have Mean and StdDeviation
      return StdDeviation * std_normal_dist + Mean;

    end function Normal;

    ------------------------------------------------------------
    -- Normal + RandomVal >= Min and RandomVal <= Max

    impure function Normal (
      Mean : real;
      StdDeviation : real;
      Min : real;
      Max : real
    ) return real is

      ------------------------------------------------------------
      variable r_random_val : real;

    begin

      if Max < Min then
        Alert(OSVVM_RANDOM_ALERTLOG_ID,
              "RandomPkg.Normal: Min: " & to_string(Min, 2) &
              " >  Max: " & to_string(Max, 2),
              FAILURE);
        return Mean;
      else

        loop

          r_random_val := Normal (Mean, StdDeviation);
          exit when r_random_val >= Min and r_random_val <= Max;

        end loop;

      end if;

      return r_random_val;

    end function Normal;

    ------------------------------------------------------------
    -- Normal + RandomVal >= Min and RandomVal <= Max

    impure function Normal (
      ------------------------------------------------------------
      Mean          : real;
      StdDeviation  : real;
      Min           : integer;
      Max           : integer;
      Exclude       : integer_vector := NULL_INTV
    ) return integer is

      variable i_random_val : integer;

    begin

      if Max < Min then
        Alert(OSVVM_RANDOM_ALERTLOG_ID,
              "RandomPkg.Normal: Min: " & to_string(Min) &
              " >  Max: " & to_string(Max),
              FAILURE);
        return integer(round(Mean));
      else

        loop

          i_random_val := integer(round(Normal(Mean, StdDeviation)));
          exit when i_random_val >= Min and i_random_val <= Max and
                     not inside(i_random_val, Exclude);

        end loop;

      end if;

      return i_random_val;

    end function Normal;

    -----------------------------------------------------------------
    -- Poisson
    --   Generate a random number with a poisson distribution
    --   Discrete distribution = only generates integral values
    --
    -- Use knuth method, per Wikipedia :
    --   http ://en.wikipedia.org/wiki/Poisson_distribution
    --
    ------------------------------------------------------------

    impure function Poisson (Mean : real) return real is

      ------------------------------------------------------------
      variable product      : Real  := 1.0;
      variable bound        : Real  := 0.0;
      variable uniform_rand  : Real := 0.0;
      variable poisson_rand  : Real := 0.0;

    begin

      bound   := exp(-1.0 * Mean);
      product := 1.0;

      -- add this check to set parameters?
      if Mean <= 0.0 or bound <= 0.0 then
        Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.Poisson: Mean < 0 or too large.  Mean = " & real'image(Mean), FAILURE);
        return Mean;
      end if;

      while (product >= bound) loop

        poisson_rand := poisson_rand + 1.0;
        uniform_rand := Uniform;
        product      := product * uniform_rand;

      end loop;

      return poisson_rand;

    end function Poisson; -- no range

    ------------------------------------------------------------
    -- Poisson + RandomVal >= Min and RandomVal < Max

    impure function Poisson (
      Mean : real;
      Min : real;
      Max : real
    ) return real is

      ------------------------------------------------------------
      variable r_random_val : real;

    begin

      if Max < Min then
        Alert(OSVVM_RANDOM_ALERTLOG_ID,
              "RandomPkg.Poisson: Min: " & to_string(Min, 2) &
              " >  Max: " & to_string(Max, 2),
              FAILURE);
        return Mean;
      else

        loop

          r_random_val := Poisson (Mean);
          exit when r_random_val >= Min and r_random_val <= Max;

        end loop;

      end if;

      return r_random_val;

    end function Poisson;

    ------------------------------------------------------------

    impure function Poisson (
      ------------------------------------------------------------
      Mean          : real;
      Min           : integer;
      Max           : integer;
      Exclude       : integer_vector := NULL_INTV
    ) return integer is

      variable i_random_val : integer;

    begin

      if Max < Min then
        Alert(OSVVM_RANDOM_ALERTLOG_ID,
              "RandomPkg.Poisson: Min: " & to_string(Min) &
              " >  Max: " & to_string(Max),
              FAILURE);
        return integer(round(Mean));
      else

        loop

          i_random_val := integer(round(Poisson (Mean)));
          exit when i_random_val >= Min and i_random_val <= Max and
                     not inside(i_random_val, Exclude);

        end loop;

      end if;

      return i_random_val;

    end function Poisson;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Randomization with range.
    --    Uses internal settings of RandomParm to deterimine distribution.
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function LocalRandInt (
      Min : integer;
      Max : integer
    ) return integer is

    ------------------------------------------------------------

    begin

      case random_parm.Distribution is

        when NONE | UNIFORM =>  return LocalUniform(Min, Max);

        when FAVOR_SMALL =>    return FavorSmall(Min, Max);

        when FAVOR_BIG =>    return FavorBig (Min, Max);

        when NORMAL =>          return Normal(random_parm.Mean, random_parm.StdDeviation, Min, Max);

        when POISSON =>         return Poisson(random_parm.Mean, Min, Max);

        when others =>

          Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.RandInt: RandomParm.Distribution not implemented", FAILURE);
          return integer'low;

      end case;

    end function LocalRandInt;

    ------------------------------------------------------------

    impure function RandInt (
      Min : integer;
      Max : integer
    ) return integer is

      ------------------------------------------------------------
      constant CK_MAX : integer := CheckMinMax("RandInt", Min, Max);

    begin

      return LocalRandInt(Min, CK_MAX);

    end function RandInt;

    ------------------------------------------------------------

    impure function RandSlv (
      Min : natural;
      Max : natural;
      Size : natural
    ) return std_logic_vector is

      ------------------------------------------------------------
      constant CK_MAX : integer := CheckMinMax("RandSlv", Min, Max);

    begin

      return std_logic_vector(to_unsigned(LocalRandInt(Min, CK_MAX), Size));

    end function RandSlv;

    ------------------------------------------------------------

    impure function RandUnsigned (
      Min : natural;
      Max : natural;
      Size : natural
    ) return Unsigned is

      ------------------------------------------------------------
      constant CK_MAX : integer := CheckMinMax("RandUnsigned", Min, Max);

    begin

      return to_unsigned(LocalRandInt(Min, CK_MAX), Size);

    end function RandUnsigned;

    ------------------------------------------------------------

    impure function RandSigned (
      Min : integer;
      Max : integer;
      Size : natural
    ) return Signed is

      ------------------------------------------------------------
      constant CK_MAX : integer := CheckMinMax("RandSigned", Min, Max);

    begin

      return to_signed(LocalRandInt(Min, CK_MAX), Size);

    end function RandSigned;

    ------------------------------------------------------------

    impure function RandIntV (
      Min : integer;
      Max : integer;
      Size : natural
    ) return integer_vector is

      ------------------------------------------------------------
      variable result : integer_vector(1 to Size);
      constant CK_MAX  : integer := CheckMinMax("RandIntV", Min, Max);

    begin

      for i in result'range loop

        result(i) := LocalRandInt(Min, CK_MAX);

      end loop;

      return result;

    end function RandIntV;

    ------------------------------------------------------------

    impure function RandIntV (
      Min : integer;
      Max : integer;
      Unique : natural;
      Size : natural
    ) return integer_vector is

      ------------------------------------------------------------
      variable result : integer_vector(1 to Size);
      variable i_unique : natural;

    begin

      -- if Unique = 0, it is more efficient to call RandIntV(Min, Max, Size)
      i_unique := Unique;

      if Max - Min + 1 < Unique then
        Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.(RandIntV | RandRealV | RandTimeV): Unique > number of values available", FAILURE);
        i_unique := Max - Min + 1;
      end if;

      for i in result'range loop

        result(i) := RandInt(Min, Max, result(maximum(1, 1 + i - i_unique) to Size));

      end loop;

      return result;

    end function RandIntV;

    ------------------------------------------------------------

    impure function LocalRandReal (
      Min : Real;
      Max : Real
    ) return real is

    ------------------------------------------------------------

    begin

      case random_parm.Distribution is

        when NONE | UNIFORM =>  return LocalUniform(Min, Max);

        when FAVOR_SMALL =>    return FavorSmall(Min, Max);

        when FAVOR_BIG =>    return FavorBig (Min, Max);

        when NORMAL =>          return Normal(random_parm.Mean, random_parm.StdDeviation, Min, Max);

        when POISSON =>         return Poisson(random_parm.Mean, Min, Max);

        when others =>

          Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.RandReal: Specified RandomParm.Distribution not implemented", FAILURE);
          return real(integer'low);

      end case;

    end function LocalRandReal;

    ------------------------------------------------------------

    impure function RandReal (
      Min : Real;
      Max : Real
    ) return real is

      ------------------------------------------------------------
      constant CK_MAX : real := CheckMinMax("RandReal", Min, Max);

    begin

      return LocalRandReal(Min, CK_MAX);

    end function RandReal;

    ------------------------------------------------------------

    impure function RandRealV (
      Min : real;
      Max : real;
      Size : natural
    ) return real_vector is

      ------------------------------------------------------------
      variable result : real_vector(1 to Size);
      constant CK_MAX  : real := CheckMinMax("RandRealV", Min, Max);

    begin

      for i in result'range loop

        result(i) := LocalRandReal(Min, CK_MAX);

      end loop;

      return result;

    end function RandRealV;

    ------------------------------------------------------------

    impure function LocalRandTime (
      Min : time;
      Max : time;
      Unit :time := ns
    ) return time is

      ------------------------------------------------------------
      variable int_val : integer;

    begin

      --  if Max - Min > 2**31 result will be out of range
      int_val := LocalRandInt(0, (Max - Min) / Unit);
      return Min + Unit * int_val;

    end function LocalRandTime;

    ------------------------------------------------------------

    impure function RandTime (
      Min : time;
      Max : time;
      Unit :time := ns
    ) return time is

      ------------------------------------------------------------
      constant CK_MAX  : time := CheckMinMax("RandTime", Min, Max);

    begin

      return LocalRandTime (Min, CK_MAX, Unit);

    end function RandTime;

    ------------------------------------------------------------

    impure function RandTimeV (
      Min : time;
      Max : time;
      Size : natural;
      Unit : time := ns
    ) return time_vector is

      ------------------------------------------------------------
      variable result : time_vector(1 to Size);
      constant CK_MAX  : time := CheckMinMax("RandTimeV", Min, Max);

    begin

      for i in result'range loop

        result(i) := LocalRandTime(Min, CK_MAX, Unit);

      end loop;

      return result;

    end function RandTimeV;

    ------------------------------------------------------------

    impure function RandTimeV (
      Min : time;
      Max : time;
      Unique : natural;
      Size : natural;
      Unit : time := ns
    ) return time_vector is

      ------------------------------------------------------------
      constant CK_MAX  : time := CheckMinMax("RandTimeV", Min, Max);

    begin

      -- if Unique = 0, it is more efficient to call RandTimeV(Min, Max, Size)
      return to_time_vector(RandIntV(Min / Unit, CK_MAX / Unit, Unique, Size), Unit);

    end function RandTimeV;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Randomization with range and exclude vector.
    --    Uses internal settings of RandomParm to deterimine distribution.
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function LocalRandInt (
      Min : integer;
      Max : integer;
      Exclude : integer_vector
    ) return integer is

    ------------------------------------------------------------

    begin

      case random_parm.Distribution is

        when NONE | UNIFORM =>  return  LocalUniform(Min, Max, Exclude);

        when FAVOR_SMALL =>    return  FavorSmall(Min, Max, Exclude);

        when FAVOR_BIG =>    return  FavorBig (Min, Max, Exclude);

        when NORMAL =>          return  Normal(random_parm.Mean, random_parm.StdDeviation, Min, Max, Exclude);

        when POISSON =>         return  Poisson(random_parm.Mean, Min, Max, Exclude);

        when others =>

          Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.RandInt: Specified RandomParm.Distribution not implemented", FAILURE);
          return integer'low;

      end case;

    end function LocalRandInt;

    ------------------------------------------------------------

    impure function RandInt (
      Min : integer;
      Max : integer;
      Exclude : integer_vector
    ) return integer is

      ------------------------------------------------------------
      constant CK_MAX : integer := CheckMinMax("RandInt", Min, Max);

    begin

      return  LocalRandInt(Min, CK_MAX, Exclude);

    end function RandInt;

    ------------------------------------------------------------

    impure function RandSlv (
      Min : natural;
      Max : natural;
      Exclude : integer_vector;
      Size  : natural
    ) return std_logic_vector is

      ------------------------------------------------------------
      constant CK_MAX : integer := CheckMinMax("RandSlv", Min, Max);

    begin

      return std_logic_vector(to_unsigned(RandInt(Min, CK_MAX, Exclude), Size));

    end function RandSlv;

    ------------------------------------------------------------

    impure function RandUnsigned (
      Min : natural;
      Max : natural;
      Exclude : integer_vector;
      Size  : natural
    ) return Unsigned is

      ------------------------------------------------------------
      constant CK_MAX : integer := CheckMinMax("RandUnsigned", Min, Max);

    begin

      return to_unsigned(RandInt(Min, CK_MAX, Exclude), Size);

    end function RandUnsigned;

    ------------------------------------------------------------

    impure function RandSigned (
      Min : integer;
      Max : integer;
      Exclude : integer_vector;
      Size  : natural
    ) return Signed is

      ------------------------------------------------------------
      constant CK_MAX : integer := CheckMinMax("RandSigned", Min, Max);

    begin

      return to_signed(RandInt(Min, CK_MAX, Exclude), Size);

    end function RandSigned;

    ------------------------------------------------------------

    impure function RandIntV (
      Min : integer;
      Max : integer;
      Exclude : integer_vector;
      Size : natural
    ) return integer_vector is

      ------------------------------------------------------------
      variable result : integer_vector(1 to Size);
      constant CK_MAX  : integer := CheckMinMax("RandIntV", Min, Max);

    begin

      for i in result'range loop

        result(i) := RandInt(Min, CK_MAX, Exclude);

      end loop;

      return result;

    end function RandIntV;

    ------------------------------------------------------------

    impure function RandIntV (
      Min : integer;
      Max : integer;
      Exclude : integer_vector;
      Unique : natural;
      Size : natural
    ) return integer_vector is

      ------------------------------------------------------------
      variable result_plus : integer_vector(1 to Size + Exclude'length);
      constant CK_MAX  : integer := CheckMinMax("RandIntV", Min, Max);

    begin

      -- if Unique = 0, it is more efficient to call RandIntV(Min, Max, Size)
      result_plus(Size + 1 to result_plus'right) := Exclude;

      for i in 1 to Size loop

        result_plus(i) := RandInt(Min, CK_MAX, result_plus(maximum(1, 1 + i - Unique) to result_plus'right));

      end loop;

      return result_plus(1 to Size);

    end function RandIntV;

    ------------------------------------------------------------

    impure function RandTime (
      Min : time;
      Max : time;
      Exclude : time_vector;
      Unit : time := ns
    ) return time is

      ------------------------------------------------------------
      variable int_val : integer;
      constant CK_MAX  : time := CheckMinMax("RandTime", Min, Max);

    begin

      --  if Min or Max > 2**31 value will be out of range
      return RandInt(Min / Unit, Max / Unit, to_integer_vector(Exclude, Unit)) * Unit;

    end function RandTime;

    ------------------------------------------------------------

    impure function RandTimeV (
      Min : time;
      Max : time;
      Exclude : time_vector;
      Size : natural;
      Unit : in time := ns
    ) return time_vector is

      ------------------------------------------------------------
      constant CK_MAX  : time := CheckMinMax("RandTimeV", Min, Max);

    begin

      return to_time_vector(RandIntV(Min / Unit, CK_MAX / Unit, to_integer_vector(Exclude, Unit), Size), Unit);

    end function RandTimeV;

    ------------------------------------------------------------

    impure function RandTimeV (
      Min : time;
      Max : time;
      Exclude : time_vector;
      Unique : natural;
      Size : natural;
      Unit : in time := ns
    ) return time_vector is

      ------------------------------------------------------------
      constant CK_MAX  : time := CheckMinMax("RandTimeV", Min, Max);

    begin

      -- if Unique = 0, it is more efficient to call RandIntV(Min, Max, Size)
      return to_time_vector(RandIntV(Min / Unit, CK_MAX / Unit, to_integer_vector(Exclude, Unit), Unique, Size), Unit);

    end function RandTimeV;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Randomly select a value within a set of values
    --    Uses internal settings of RandomParm to deterimine distribution.
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function RandInt (A : integer_vector) return integer is

      ------------------------------------------------------------
      alias A_norm : integer_vector(1 to A'length) is A;

    begin

      return A_norm(RandInt(1, A'length));

    end function RandInt;

    ------------------------------------------------------------

    impure function RandReal (A : real_vector) return real is

      ------------------------------------------------------------
      alias A_norm : real_vector(1 to A'length) is A;

    begin

      return A_norm(RandInt(1, A'length));

    end function RandReal;

    ------------------------------------------------------------

    impure function RandTime (A : time_vector) return time is

      ------------------------------------------------------------
      alias A_norm : time_vector(1 to A'length) is A;

    begin

      return A_norm(RandInt(1, A'length));

    end function RandTime;

    ------------------------------------------------------------

    impure function RandSlv (
      A : integer_vector;
      Size : natural
    ) return std_logic_vector is

    ------------------------------------------------------------

    begin

      return std_logic_vector(to_unsigned(RandInt(A), Size));

    end function RandSlv;

    ------------------------------------------------------------

    impure function RandUnsigned (
      A : integer_vector;
      Size : natural
    ) return Unsigned is

    ------------------------------------------------------------

    begin

      return to_unsigned(RandInt(A), Size);

    end function RandUnsigned;

    ------------------------------------------------------------

    impure function RandSigned (
      A : integer_vector;
      Size : natural
    ) return Signed is

    ------------------------------------------------------------

    begin

      return to_signed(RandInt(A), Size);

    end function RandSigned;

    ------------------------------------------------------------

    impure function RandIntV (
      A : integer_vector;
      Size : natural
    ) return integer_vector is

      ------------------------------------------------------------
      variable result : integer_vector(1 to Size);

    begin

      for i in result'range loop

        result(i) := RandInt(A);

      end loop;

      return result;

    end function RandIntV;

    ------------------------------------------------------------

    impure function RandIntV (
      A : integer_vector;
      Unique : natural;
      Size : natural
    ) return integer_vector is

      ------------------------------------------------------------
      variable result : integer_vector(1 to Size);
      variable i_unique : natural;

    begin

      -- if Unique = 0, it is more efficient to call RandIntV(A, Size)
      -- require A'length >= Unique
      i_unique := Unique;

      if A'length < Unique then
        Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.RandIntV: Unique > length of set of values", FAILURE);
        i_unique := A'length;
      end if;

      for i in result'range loop

        result(i) := RandInt(A, result(maximum(1, 1 + i - i_unique) to Size));

      end loop;

      return result;

    end function RandIntV;

    ------------------------------------------------------------

    impure function RandRealV (
      A : real_vector;
      Size : natural
    ) return real_vector is

      ------------------------------------------------------------
      variable result : real_vector(1 to Size);

    begin

      for i in result'range loop

        result(i) := RandReal(A);

      end loop;

      return result;

    end function RandRealV;

    ------------------------------------------------------------

    impure function RandRealV (
      A : real_vector;
      Unique : natural;
      Size : natural
    ) return real_vector is

      ------------------------------------------------------------
      alias A_norm : real_vector(1 to A'length) is A;
      variable result : real_vector(1 to Size);
      variable int_result : integer_vector(result'range);

    begin

      -- randomly generate indices
      int_result := RandIntV(1, A'length, Unique, Size);
      -- translate indicies into result values
      for i in result'range loop

        result(i) := A_norm(int_result(i));

      end loop;

      return result;

    end function RandRealV;

    ------------------------------------------------------------

    impure function RandTimeV (
      A : time_vector;
      Size : natural
    ) return time_vector is

      ------------------------------------------------------------
      variable result : time_vector(1 to Size);

    begin

      for i in result'range loop

        result(i) := RandTime(A);

      end loop;

      return result;

    end function RandTimeV;

    ------------------------------------------------------------

    impure function RandTimeV (
      A : time_vector;
      Unique : natural;
      Size : natural
    ) return time_vector is

      ------------------------------------------------------------
      alias A_norm : time_vector(1 to A'length) is A;
      variable result : time_vector(1 to Size);
      variable int_result : integer_vector(result'range);

    begin

      -- randomly generate indices
      int_result := RandIntV(1, A'length, Unique, Size);
      -- translate indicies into result values
      for i in result'range loop

        result(i) := A_norm(int_result(i));

      end loop;

      return result;

    end function RandTimeV;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Randomly select a value within a set of values with exclude values (so can skip last or last n)
    --    Uses internal settings of RandomParm to deterimine distribution.
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function RandInt (
      A : integer_vector;
      Exclude : integer_vector
    ) return integer is

      ------------------------------------------------------------
      variable new_a : integer_vector(1 to A'length);
      variable new_a_length : natural;

    begin

      -- Remove Exclude from A
      RemoveExclude(A, Exclude, new_a, new_a_length);
      -- Randomize Index
      return new_a(RandInt(1, new_a_length));

    end function RandInt;

    ------------------------------------------------------------

    impure function RandReal (
      A : real_vector;
      Exclude : real_vector
    ) return real is

      ------------------------------------------------------------
      variable new_a : real_vector(1 to A'length);
      variable new_a_length : natural;

    begin

      -- Remove Exclude from A
      RemoveExclude(A, Exclude, new_a, new_a_length);
      -- Randomize Index
      return new_a(RandInt(1, new_a_length));

    end function RandReal;

    ------------------------------------------------------------

    impure function RandTime (
      A : time_vector;
      Exclude : time_vector
    ) return time is

      ------------------------------------------------------------
      variable new_a : time_vector(1 to A'length);
      variable new_a_length : natural;

    begin

      -- Remove Exclude from A
      RemoveExclude(A, Exclude, new_a, new_a_length);
      -- Randomize Index
      return new_a(RandInt(1, new_a_length));

    end function RandTime;

    ------------------------------------------------------------

    impure function RandSlv (
      A : integer_vector;
      Exclude : integer_vector;
      Size : natural
    ) return std_logic_vector is

    ------------------------------------------------------------

    begin

      return std_logic_vector(to_unsigned(RandInt(A, Exclude), Size));

    end function RandSlv;

    ------------------------------------------------------------

    impure function RandUnsigned (
      A : integer_vector;
      Exclude : integer_vector;
      Size : natural
    ) return Unsigned is

    ------------------------------------------------------------

    begin

      return to_unsigned(RandInt(A, Exclude), Size);

    end function RandUnsigned;

    ------------------------------------------------------------

    impure function RandSigned (
      A : integer_vector;
      Exclude : integer_vector;
      Size : natural
    ) return Signed is

    ------------------------------------------------------------

    begin

      return to_signed(RandInt(A, Exclude), Size);

    end function RandSigned;

    ------------------------------------------------------------

    impure function RandIntV (
      A : integer_vector;
      Exclude : integer_vector;
      Size : natural
    ) return integer_vector is

      ------------------------------------------------------------
      variable result : integer_vector(1 to Size);
      variable new_a  : integer_vector(1 to A'length);
      variable new_a_length : natural;

    begin

      -- Remove Exclude from A
      RemoveExclude(A, Exclude, new_a, new_a_length);
      -- Randomize Index
      for i in result'range loop

        result(i) := new_a(RandInt(1, new_a_length));

      end loop;

      return result;

    end function RandIntV;

    ------------------------------------------------------------

    impure function RandIntV (
      A : integer_vector;
      Exclude : integer_vector;
      Unique : natural;
      Size : natural
    ) return integer_vector is

      ------------------------------------------------------------
      variable result : integer_vector(1 to Size);
      variable new_a  : integer_vector(1 to A'length);
      variable new_a_length : natural;
      variable i_unique : natural;

    begin

      -- if Unique = 0, it is more efficient to call RandIntV(Min, Max, Size)
      -- Remove Exclude from A
      RemoveExclude(A, Exclude, new_a, new_a_length);
      -- Require NewALength >= Unique
      i_unique := Unique;

      if new_a_length < Unique then
        Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.RandIntV: Unique > Length of Set A - Exclude", FAILURE);
        i_unique := new_a_length;
      end if;

      -- Randomize using exclude list of Unique # of newly generated values
      for i in result'range loop

        result(i) := RandInt(new_a(1 to new_a_length), result(maximum(1, 1 + i - i_unique) to Size));

      end loop;

      return result;

    end function RandIntV;

    ------------------------------------------------------------

    impure function RandRealV (
      A : real_vector;
      Exclude : real_vector;
      Size : natural
    ) return real_vector is

      ------------------------------------------------------------
      variable result : real_vector(1 to Size);
      variable new_a  : real_vector(1 to A'length);
      variable new_a_length : natural;

    begin

      -- Remove Exclude from A
      RemoveExclude(A, Exclude, new_a, new_a_length);
      -- Randomize Index
      for i in result'range loop

        result(i) := new_a(RandInt(1, new_a_length));

      end loop;

      return result;

    end function RandRealV;

    ------------------------------------------------------------

    impure function RandRealV (
      A : real_vector;
      Exclude : real_vector;
      Unique : natural;
      Size : natural
    ) return real_vector is

      ------------------------------------------------------------
      variable result : real_vector(1 to Size);
      variable new_a  : real_vector(1 to A'length);
      variable new_a_length : natural;
      variable i_unique : natural;

    begin

      -- if Unique = 0, it is more efficient to call RandRealV(Min, Max, Size)
      -- Remove Exclude from A
      RemoveExclude(A, Exclude, new_a, new_a_length);
      -- Require NewALength >= Unique
      i_unique := Unique;

      if new_a_length < Unique then
        Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.RandRealV: Unique > Length of Set A - Exclude", FAILURE);
        i_unique := new_a_length;
      end if;

      -- Randomize using exclude list of Unique # of newly generated values
      for i in result'range loop

        result(i) := RandReal(new_a(1 to new_a_length), result(maximum(1, 1 + i - i_unique) to Size));

      end loop;

      return result;

    end function RandRealV;

    ------------------------------------------------------------

    impure function RandTimeV (
      A : time_vector;
      Exclude : time_vector;
      Size : natural
    ) return time_vector is

      ------------------------------------------------------------
      variable result : time_vector(1 to Size);
      variable new_a  : time_vector(1 to A'length);
      variable new_a_length : natural;

    begin

      -- Remove Exclude from A
      RemoveExclude(A, Exclude, new_a, new_a_length);
      -- Randomize Index
      for i in result'range loop

        result(i) := new_a(RandInt(1, new_a_length));

      end loop;

      return result;

    end function RandTimeV;

    ------------------------------------------------------------

    impure function RandTimeV (
      A : time_vector;
      Exclude : time_vector;
      Unique : natural;
      Size : natural
    ) return time_vector is

      ------------------------------------------------------------
      variable result : time_vector(1 to Size);
      variable new_a  : time_vector(1 to A'length);
      variable new_a_length : natural;
      variable i_unique : natural;

    begin

      -- if Unique = 0, it is more efficient to call RandRealV(Min, Max, Size)
      -- Remove Exclude from A
      RemoveExclude(A, Exclude, new_a, new_a_length);
      -- Require NewALength >= Unique
      i_unique := Unique;

      if new_a_length < Unique then
        Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.RandTimeV: Unique > Length of Set A - Exclude", FAILURE);
        i_unique := new_a_length;
      end if;

      -- Randomize using exclude list of Unique # of newly generated values
      for i in result'range loop

        result(i) := RandTime(new_a(1 to new_a_length), result(maximum(1, 1 + i - i_unique) to Size));

      end loop;

      return result;

    end function RandTimeV;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Basic Discrete Distributions
    --    Always uses Uniform
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function DistInt (Weight : integer_vector) return integer is

      ------------------------------------------------------------
      variable dist_array : integer_vector(weight'range);
      variable sum : integer;
      variable i_random_val : integer;

    begin

      dist_array := Weight;
      sum        := 0;

      for i in dist_array'range loop

        dist_array(i) := dist_array(i) + sum;

        if dist_array(i) < sum then
          Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.DistInt: negative weight or sum > 31 bits", FAILURE);
          return dist_array'low; -- allows debugging vs integer'left, out of range
        end if;

        sum := dist_array(i);

      end loop;

      if sum >= 1 then
        i_random_val := Uniform(1, sum);

        for i in dist_array'range loop

          if i_random_val <= dist_array(i) then
            return i;
          end if;

        end loop;

        Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.DistInt: randomization failed", FAILURE);
      else
        Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.DistInt: No randomization weights", FAILURE);
      end if;

      return dist_array'low; -- allows debugging vs integer'left, out of range

    end function DistInt;

    ------------------------------------------------------------

    impure function DistSlv (
      Weight : integer_vector;
      Size  : natural
    ) return std_logic_vector is

    ------------------------------------------------------------

    begin

      return std_logic_vector(to_unsigned(DistInt(Weight), Size));

    end function DistSlv;

    ------------------------------------------------------------

    impure function DistUnsigned (
      Weight : integer_vector;
      Size  : natural
    ) return unsigned is

    ------------------------------------------------------------

    begin

      return to_unsigned(DistInt(Weight), Size);

    end function DistUnsigned;

    ------------------------------------------------------------

    impure function DistSigned (
      Weight : integer_vector;
      Size  : natural
    ) return signed is

    ------------------------------------------------------------

    begin

      return to_signed(DistInt(Weight), Size);

    end function DistSigned;

    ------------------------------------------------------------

    impure function DistBool (Weight : NaturalVBoolType) return boolean is

      ------------------------------------------------------------
      variable full_weight : integer_vector(0 to 1) := (others => 0);

    begin

      for i in Weight'range loop

        full_weight(boolean'pos(i)) := Weight(i);

      end loop;

      return boolean'val(DistInt(full_weight));

    end function DistBool;

    ------------------------------------------------------------

    impure function DistSl (Weight : NaturalVSlType) return std_logic is

      ------------------------------------------------------------
      variable full_weight : integer_vector(0 to 8) := (others => 0);

    begin

      for i in Weight'range loop

        full_weight(std_logic'pos(i)) := Weight(i);

      end loop;

      return std_logic'val(DistInt(full_weight));

    end function DistSl;

    ------------------------------------------------------------

    impure function DistBit (Weight : NaturalVBitType) return bit is

      ------------------------------------------------------------
      variable full_weight : integer_vector(0 to 1) := (others => 0);

    begin

      for i in Weight'range loop

        full_weight(bit'pos(i)) := Weight(i);

      end loop;

      return bit'val(DistInt(full_weight));

    end function DistBit;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Basic Distributions with exclude values (so can skip last or last n)
    --    Always uses Uniform via DistInt
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function DistInt (
      Weight : integer_vector;
      Exclude : integer_vector
    ) return integer is

      ------------------------------------------------------------
      variable dist_array : integer_vector(weight'range);
      variable exclude_temp : integer;

    begin

      dist_array := Weight;

      for i in Exclude'range loop

        exclude_temp := Exclude(i);

        if exclude_temp >= dist_array'low and exclude_temp <= dist_array'high then
          dist_array(exclude_temp) := 0;
        end if;

      end loop;

      return DistInt(dist_array);

    end function DistInt;

    ------------------------------------------------------------

    impure function DistSlv (
      Weight : integer_vector;
      Exclude : integer_vector;
      Size  : natural
    ) return std_logic_vector is

    ------------------------------------------------------------

    begin

      return std_logic_vector(to_unsigned(DistInt(Weight, Exclude), Size));

    end function DistSlv;

    ------------------------------------------------------------

    impure function DistUnsigned (
      Weight : integer_vector;
      Exclude : integer_vector;
      Size  : natural
    ) return unsigned is

    ------------------------------------------------------------

    begin

      return to_unsigned(DistInt(Weight, Exclude), Size);

    end function DistUnsigned;

    ------------------------------------------------------------

    impure function DistSigned (
      Weight : integer_vector;
      Exclude : integer_vector;
      Size  : natural
    ) return signed is

    ------------------------------------------------------------

    begin

      return to_signed(DistInt(Weight, Exclude), Size);

    end function DistSigned;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Distribution for sparse values
    --    Always uses Uniform via DistInt
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function DistValInt (A : DistType) return integer is

      ------------------------------------------------------------
      variable dist_array : integer_vector(0 to A'length - 1);
      alias DistRecArray : DistType(dist_array'range) is A;

    begin

      for i in dist_array'range loop

        dist_array(i) := DistRecArray(i).Weight;

      end loop;

      return DistRecArray(DistInt(dist_array)).Value;

    end function DistValInt;

    ------------------------------------------------------------

    impure function DistValSlv (
      A : DistType;
      Size  : natural
    ) return std_logic_vector is

    ------------------------------------------------------------

    begin

      return std_logic_vector(to_unsigned(DistValInt(A), Size));

    end function DistValSlv;

    ------------------------------------------------------------

    impure function DistValUnsigned (
      A : DistType;
      Size  : natural
    ) return unsigned is

    ------------------------------------------------------------

    begin

      return to_unsigned(DistValInt(A), Size);

    end function DistValUnsigned;

    ------------------------------------------------------------

    impure function DistValSigned (
      A : DistType;
      Size  : natural
    ) return signed is

    ------------------------------------------------------------

    begin

      return to_signed(DistValInt(A), Size);

    end function DistValSigned;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Distribution for sparse values with exclude values (so can skip last or last n)
    --    Always uses Uniform via DistInt
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function DistValInt (
      A : DistType;
      Exclude : integer_vector
    ) return integer is

      ------------------------------------------------------------
      variable dist_array : integer_vector(0 to A'length - 1);
      alias DistRecArray : DistType(dist_array'range) is A;

    begin

      for i in DistRecArray'range loop

        if inside(DistRecArray(i).Value, exclude) then
          dist_array(i) := 0; -- exclude
        else
          dist_array(i) := DistRecArray(i).Weight;
        end if;

      end loop;

      return DistRecArray(DistInt(dist_array)).Value;

    end function DistValInt;

    ------------------------------------------------------------

    impure function DistValSlv (
      A : DistType;
      Exclude : integer_vector;
      Size  : natural
    ) return std_logic_vector is

    ------------------------------------------------------------

    begin

      return std_logic_vector(to_unsigned(DistValInt(A, Exclude), Size));

    end function DistValSlv;

    ------------------------------------------------------------

    impure function DistValUnsigned (
      A : DistType;
      Exclude : integer_vector;
      Size  : natural
    ) return unsigned is

    ------------------------------------------------------------

    begin

      return to_unsigned(DistValInt(A, Exclude), Size);

    end function DistValUnsigned;

    ------------------------------------------------------------

    impure function DistValSigned (
      A : DistType;
      Exclude : integer_vector;
      Size  : natural
    ) return signed is

    ------------------------------------------------------------

    begin

      return to_signed(DistValInt(A, Exclude), Size);

    end function DistValSigned;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    -- Large vector handling.
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function RandUnsigned (Size : natural) return unsigned is

      ------------------------------------------------------------
      constant NUM_LOOPS : integer := integer(ceil(real(Size) / 30.0));
      constant REMAIN : integer    := (Size - 1) mod 30 + 1; -- range 1 to 30

      variable rand_val : unsigned(1 to Size);

    begin

      if size = 0 then
        return NULL_UV; -- Null array
      end if;

      for i in 0 to NUM_LOOPS - 2 loop

        rand_val(1 + 30 * i to 30 + 30 * i) := to_unsigned(RandInt(0, 2 ** 30 - 1), 30);

      end loop;

      rand_val(1 + 30 * (NUM_LOOPS - 1) to REMAIN + 30 * (NUM_LOOPS - 1)) := to_unsigned(RandInt(0, 2 ** REMAIN - 1), REMAIN);
      return rand_val;

    end function RandUnsigned;

    ------------------------------------------------------------

    impure function RandSlv (Size : natural) return std_logic_vector is

    ------------------------------------------------------------

    begin

      return std_logic_vector(RandUnsigned(Size));

    end function RandSlv;

    ------------------------------------------------------------

    impure function RandSigned (Size : natural) return signed is

    ------------------------------------------------------------

    begin

      return signed(RandUnsigned(Size));

    end function RandSigned;

    ------------------------------------------------------------

    impure function SizeByLeftMostBit (A : unsigned) return integer is

      ------------------------------------------------------------
      alias normA : unsigned (A'length downto 1) is A;

    begin

      for i in normA'range loop

        if normA(i) = '1' then
          return i;
        end if;

      end loop;

      return -1;

    end function SizeByLeftMostBit;

    ------------------------------------------------------------

    impure function RandUnsigned (Max : unsigned) return unsigned is

      ------------------------------------------------------------
      alias normMax : unsigned (Max'length downto 1) is Max;
      variable result : unsigned(Max'range) := (others => '0');
      alias normResult : unsigned(normMax'range) is result;
      variable size : integer;

    begin

      -- Size = -1 if not found or Max'length = 0
      size := SizeByLeftMostBit(Max);

      if size > 0 then

        loop

          normResult(size downto 1) := RandUnsigned(size);
          exit when normResult <= Max;

        end loop;

        return result; -- = normResult with range same as Max
      else
        return resize("0", Max'length);
      end if;

    end function RandUnsigned;

    -- Working version that scales the value
    -- impure function RandUnsigned (Max : unsigned) return unsigned is
    --   constant MaxVal  : unsigned(Max'length+3 downto 1) := (others => '1') ;
    -- begin
    --   if max'length > 0 then
    --     -- "Max'length+3" creates 3 guard bits
    --     return resize( RandUnsigned(Max'length+3) * ('0'&Max+1) / ('0'&MaxVal+1), Max'length) ;
    --   else
    --     return NULL_UV ; -- Null Array
    --   end if ;
    -- end function RandUnsigned ;

    ------------------------------------------------------------

    impure function RandSlv (Max : std_logic_vector) return std_logic_vector is

    ------------------------------------------------------------

    begin

      return std_logic_vector(RandUnsigned(unsigned(Max)));

    end function RandSlv;

    ------------------------------------------------------------

    impure function RandSigned (Max : signed) return signed is

    ------------------------------------------------------------

    begin

      if max'length > 0 then
        AlertIf (OSVVM_RANDOM_ALERTLOG_ID, Max < 0, "RandomPkg.RandSigned: Max < 0", FAILURE);
        return signed(RandUnsigned(unsigned(Max)));
      else
        return NULL_SV; -- Null Array
      end if;

    end function RandSigned;

    ------------------------------------------------------------

    impure function RandUnsigned (
      Min : unsigned;
      Max : unsigned
    ) return unsigned is

      ------------------------------------------------------------
      constant LEN : integer := maximum(Max'length, Min'length);

    begin

      if LEN > 0 and Min <= Max then
        return RandUnsigned(Max - Min) + Min;
      else
        if Len > 0 then
          Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.RandUnsigned: Max < Min", FAILURE);
        end if;
        return NULL_UV;
      end if;

    end function RandUnsigned;

    ------------------------------------------------------------

    impure function RandSlv (
      Min : std_logic_vector;
      Max : std_logic_vector
    ) return std_logic_vector is

      ------------------------------------------------------------
      constant LEN : integer := maximum(Max'length, Min'length);

    begin

      if LEN > 0 and Min <= Max then
        return RandSlv(Max - Min) + Min;
      else
        if Len > 0 then
          Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.RandSlv: Max < Min", FAILURE);
        end if;
        return NULL_SlV;
      end if;

    end function RandSlv;

    ------------------------------------------------------------

    impure function RandSigned (
      Min : signed;
      Max : signed
    ) return signed is

      ------------------------------------------------------------
      constant LEN : integer := maximum(Max'length, Min'length);

    begin

      if LEN > 0 and Min <= Max then
        return resize(RandSigned(resize(Max, LEN + 1) - resize(Min, LEN + 1)) + Min, LEN);
      else
        if Len > 0 then
          Alert(OSVVM_RANDOM_ALERTLOG_ID, "RandomPkg.RandSigned: Max < Min", FAILURE);
        end if;
        return NULL_SV;
      end if;

    end function RandSigned;

    --- ///////////////////////////////////////////////////////////////////////////
    --
    --  Convenience Functions.  Resolve into calls into the other functions
    --
    --- ///////////////////////////////////////////////////////////////////////////
    ------------------------------------------------------------

    impure function RandReal return real is

    ------------------------------------------------------------

    begin

      return RandReal(0.0, 1.0);

    end function RandReal;

    ------------------------------------------------------------

    impure function RandReal (Max : Real) return real is  -- 0.0 to Max

    ------------------------------------------------------------

    begin

      return RandReal(0.0, Max);

    end function RandReal;

    ------------------------------------------------------------

    impure function RandInt (Max : integer) return integer is

    ------------------------------------------------------------

    begin

      return RandInt(0, Max);

    end function RandInt;

    ------------------------------------------------------------

    impure function RandSlv (
      Max : natural;
      Size : natural
    ) return std_logic_vector is

    ------------------------------------------------------------

    begin

      return std_logic_vector(to_unsigned(RandInt(0, Max), Size));

    end function RandSlv;

    ------------------------------------------------------------

    impure function RandUnsigned (
      Max : natural;
      Size : natural
    ) return Unsigned is

    ------------------------------------------------------------

    begin

      return to_unsigned(RandInt(0, Max), Size);

    end function RandUnsigned;

    ------------------------------------------------------------

    impure function RandSigned (
      Max : integer;
      Size : natural
    ) return Signed is

    ------------------------------------------------------------

    begin

      -- chose 0 to Max rather than -Max to +Max to be same as RandUnsigned, either seems logical
      return to_signed(RandInt(0, Max), Size);

    end function RandSigned;

    ------------------------------------------------------------

    impure function RandBool return boolean is

    ------------------------------------------------------------

    begin

      return RandInt(1) = 1;

    end function RandBool;

    ------------------------------------------------------------

    impure function RandSl return std_logic is

    ------------------------------------------------------------

    begin

      return std_logic'val(RandInt(8));

    end function RandSl;

    ------------------------------------------------------------

    impure function RandBit return bit is

    ------------------------------------------------------------

    begin

      return bit'val(RandInt(1));

    end function RandBit;

  end protected body RandomPType;

end RandomPkg;
