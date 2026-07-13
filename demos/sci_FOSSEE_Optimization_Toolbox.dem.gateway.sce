// Copyright (C) 2015 - IIT Bombay - FOSSEE
//
// This file must be used under the terms of the CeCILL.
// This source file is licensed as described in the file COPYING, which
// you should have received as part of this distribution.  The terms
// are also available at
// http://www.cecill.info/licences/Licence_CeCILL_V2-en.txt
// Author: Harpreet Singh and Georgey John
// Organization: FOSSEE, IIT Bombay
// Email: toolbox@scilab.in

demopath = get_absolute_file_path("sci_FOSSEE_Optimization_Toolbox.dem.gateway.sce");

// The demo files carry the fot_ prefix (only lsqnonneg does not); the old list
// pointed at pre-rename names, so 14 of 15 entries resolved to missing files.
// Symphony/SymphonyMat are omitted: that backend is not built on macOS.
subdemolist = [
    "Linprog",      "fot_linprog.dem.sce"
    "Intlinprog",   "fot_intlinprog.dem.sce"
    "Quadprog",     "fot_quadprog.dem.sce"
    "QuadprogCLP",  "fot_quadprogCLP.dem.sce"
    "QuadprogMat",  "fot_quadprogmat.dem.sce"
    "Intquadprog",  "fot_intquadprog.dem.sce"
    "Lsqlin",       "fot_lsqlin.dem.sce"
    "Lsqnonlin",    "fot_lsqnonlin.dem.sce"
    "Lsqnonneg",    "lsqnonneg.dem.sce"
    "Fminunc",      "fot_fminunc.dem.sce"
    "Intfminunc",   "fot_intfminunc.dem.sce"
    "Fminbnd",      "fot_fminbnd.dem.sce"
    "Intfminbnd",   "fot_intfminbnd.dem.sce"
    "Fmincon",      "fot_fmincon.dem.sce"
    "Intfmincon",   "fot_intfmincon.dem.sce"
    "Fminimax",     "fot_fminimax.dem.sce"
    "Intfminimax",  "fot_intfminimax.dem.sce"
    "Fgoalattain",  "fot_fgoalattain.dem.sce"
];

subdemolist(:,2) = demopath + subdemolist(:,2);
