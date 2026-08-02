// build_macos.sce - macOS arm64 / Scilab 2027 build of the FOSSEE Optimization Toolbox.
//
// Phase 1: Ipopt (NLP), Clp (LP/QP) and Cbc (integer LP) via Homebrew.
//   Bonmin-backed integer-NLP (intfmincon/intfminunc/intfminbnd/intquadprog) and the
//   Symphony MILP backend are deferred to Phase 2 - Bonmin is not on Homebrew and needs
//   a COIN-OR source build. The upstream sci_gateway/cpp/builder_gateway_cpp.sce Darwin
//   branch is broken (points -L at library files, no -l flags, expects a Mac thirdparty
//   tree that does not exist on arm64); this script replaces it for the macOS build.
//
// Usage:  <SCI>/bin/scilab -nwni -f build_macos.sce
mode(-1); lines(0);

tb_dir = get_absolute_file_path("build_macos.sce");
gw_dir = fullfile(tb_dir, "sci_gateway", "cpp");
title  = "FOSSEE_Optimization_Toolbox";

// --- solver flags from pkg-config, so they track the installed keg/prefix versions
//     instead of hardcoded paths (which break on every brew bump) ---
// Phase 2 (Bonmin integer-NLP) is built automatically when a Bonmin build is found at
// ~/.local/bonmin (bonmin.pc subsumes ipopt/cbc/clp/osi/coinutils); otherwise Phase 1 only.
pcpath = getenv("HOME") + "/.local/bonmin/lib/pkgconfig:" + ..
         "/opt/homebrew/lib/pkgconfig:/opt/homebrew/opt/clp/lib/pkgconfig:" + ..
         "/opt/homebrew/opt/cbc/lib/pkgconfig:/opt/homebrew/opt/osi/lib/pkgconfig:" + ..
         "/opt/homebrew/opt/coinutils/lib/pkgconfig:/opt/homebrew/opt/cgl/lib/pkgconfig:" + ..
         "/opt/homebrew/opt/ipopt/lib/pkgconfig";
pc         = "PKG_CONFIG_PATH=" + pcpath + " pkg-config ";
has_bonmin = (stripblanks(unix_g(pc + "--exists bonmin && echo yes")) == "yes");
if has_bonmin then
    pcmods = "bonmin";                     // pulls ipopt + cbc + clp + osi + coinutils too
    mprintf("Bonmin found: building Phase 1 + Phase 2 (integer-NLP).\n");
else
    pcmods = "ipopt osi-clp cbc";
    mprintf("Bonmin not found: Phase 1 only (build Bonmin to ~/.local/bonmin for Phase 2).\n");
end
cflags_pc = stripblanks(unix_g(pc + "--cflags " + pcmods));
libs_pc   = stripblanks(unix_g(pc + "--libs " + pcmods));
if cflags_pc == "" then
    error("pkg-config could not resolve the solvers - brew install ipopt clp cbc.");
end

// -I gettext: macOS has no libintl.h on the default path; Scilab's localization.h needs it.
// -I call_scilab: a Bonmin gateway (sci_minbndTMINLP.cpp) includes call_scilab.h, which
// is not on the toolbox gateway's default include path.
C_Flags     = "-D__USE_DEPRECATED_STACK_FUNCTIONS__ -w -fpermissive -I/opt/homebrew/opt/gettext/include -I" + SCI + "/modules/call_scilab/includes -I" + gw_dir + " " + cflags_pc;
Linker_Flag = libs_pc;

// GCC runtime: Homebrew g++ links -lemutls_w (emulated TLS) but its built-in gcc lib
// search path goes stale after a gcc bump; add the current gcc lib dir explicitly
// (derived via the version-independent 'current' symlink).
gcc_lib = stripblanks(unix_g("dirname $(ls /opt/homebrew/lib/gcc/current/gcc/*/*/libemutls_w.a 2>/dev/null | head -1)"));
if gcc_lib <> "" then Linker_Flag = Linker_Flag + " -L" + gcc_lib; end
// Bonmin/openblas also pull -lgfortran, which lives in the top-level current gcc lib dir.
if isdir("/opt/homebrew/lib/gcc/current") then Linker_Flag = Linker_Flag + " -L/opt/homebrew/lib/gcc/current"; end
disp("CFLAGS: " + C_Flags);
disp("LIBS  : " + Linker_Flag);

// --- Phase 1 gateway entry points ---
Function_Names = [
    "linearprog",    "sci_linearprog",    "csci6";   // LP  (Clp)
    "rmps",          "sci_rmps",          "csci6";   // read MPS
    "quadprog_CLP",  "sci_quadprog_CLP",  "csci6";   // QP  (Clp)
    "solveqp",       "sci_solveqp",       "csci6";   // QP  (Ipopt)
    "solveminuncp",  "sci_solveminuncp",  "csci6";   // fminunc (Ipopt)
    "solveminbndp",  "sci_solveminbndp",  "csci6";   // fminbnd (Ipopt)
    "solveminconp",  "sci_solveminconp",  "csci6";   // fmincon (Ipopt)
    "matintlinprog", "sci_matintlinprog", "csci6";   // integer LP, matrix (Cbc)
    "mpsintlinprog", "sci_mpsintlinprog", "csci6";   // integer LP, MPS    (Cbc)
    "fotversion",    "sci_fotversion",    "csci6";
];

// --- Phase 1 sources (Ipopt + Clp + Cbc; Bonmin/Symphony omitted) ---
Files = [
    "sci_iofunc.cpp";                                    // shared I/O helpers
    "sci_QuadNLP.cpp";   "sci_ipoptquadprog.cpp";        // Ipopt QP
    "sci_minuncNLP.cpp"; "sci_ipoptfminunc.cpp";         // Ipopt unconstrained
    "sci_minbndNLP.cpp"; "sci_ipoptfminbnd.cpp";         // Ipopt bounded
    "sci_minconNLP.cpp"; "sci_ipoptfmincon.cpp";         // Ipopt constrained
    "sci_LinProg.cpp";   "read_mps.cpp"; "sci_quadprogCLP.cpp";   // Clp
    "sci_intlinprog_matrixcpp.cpp"; "sci_intlinprog_mpscpp.cpp";  // Cbc integer LP
    "sci_fotversion.cpp";
];

// --- Phase 2 entry points + sources (Bonmin integer-NLP), only when Bonmin is present ---
if has_bonmin then
    Function_Names = [ Function_Names ;
        "solveintqp",    "sci_solveintqp", "csci6";   // integer QP      (Bonmin)
        "inter_fminunc", "cpp_intfminunc", "csci6";   // integer fminunc (Bonmin)
        "inter_fminbnd", "cpp_intfminbnd", "csci6";   // integer fminbnd (Bonmin)
        "inter_fmincon", "cpp_intfmincon", "csci6";   // integer fmincon (Bonmin)
    ];
    Files = [ Files ;
        "sci_minuncTMINLP.cpp"; "cpp_intfminunc.cpp";
        "sci_minbndTMINLP.cpp"; "cpp_intfminbnd.cpp";
        "sci_minconTMINLP.cpp"; "cpp_intfmincon.cpp";
        "sci_QuadTMINLP.cpp";   "sci_intquadprog.cpp";
    ];
end

// --- build gateway + loaders + macros ---
tbx_build_gateway(title, Function_Names, Files, gw_dir, [], Linker_Flag, C_Flags);
tbx_build_gateway_loader(["cpp"], fullfile(tb_dir, "sci_gateway"));
tbx_builder_macros(tb_dir);
tbx_build_loader(tb_dir);

disp("=== FOSSEE Optimization Toolbox: Phase-1 macOS build finished ===");
// Only quit when this script IS the entry point. tbx_build sets
// TBX_NESTED_BUILD before exec'ing us; quitting there would kill the
// whole 54-toolbox rebuild loop, not just this build.
if ~exists("TBX_NESTED_BUILD") then
    quit;
end
