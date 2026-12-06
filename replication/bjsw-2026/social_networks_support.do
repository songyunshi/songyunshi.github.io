********************************************************************************
* Replication code for:
*   Shi, S., Peng, C., Yuan, J., Zhao, L., Chen, Y. C., & Yip, P. S. F. (2026).
*   Poison or antidote? The role of social networks in social support among
*   people living in poverty. British Journal of Social Work.
*   https://doi.org/10.1093/bjsw/bcag305
*
* Data     : Hong Kong Poverty Panel Survey, waves 1 and 2, long format
*            (Friends_long.dta). The data are not included; see README.md.
* Software : Stata 15 or later, with the user-written packages estout and
*            coefplot (installed below if missing).
* Run time : a few minutes.
*
* Sections
*   0. Set-up
*   1. Analytic sample
*   2. Multiple imputation (20 imputations, chained equations)
*   3. Random-effects models, full sample
*   4. Interaction models: network characteristics x poverty, by gender
*   5. Models by gender and poverty status
*   6. Figure: coefficients of network characteristics
*   7. Sensitivity analysis: household income instead of poverty status
*   8. Descriptive statistics and descriptive figures
********************************************************************************

version 15
clear all
set more off

* ---- 0. Set-up ---------------------------------------------------------------
* Change these two folders before running.
global data "C:/path/to/data"      // folder that contains Friends_long.dta
global out  "C:/path/to/output"    // folder for tables, figures and the log

capture mkdir "$out"
capture log close
log using "$out/replication_log.txt", replace text

foreach pkg in estout coefplot {
    capture which `pkg'
    if _rc ssc install `pkg'
}

set scheme s2color

* Variables
*   Outcomes (social support, ordinal) : s7_1_x daily living, s7_2_x information,
*                                        s7_3_x financial
*   Network characteristics            : p5c_x number of friends (p5c_x_n =
*                                        quintiles), p5cii_x homogeneity,
*                                        p5ciii_x friends' highest status,
*                                        div_x heterogeneity
*   Poverty                            : pov_60_x (1 = poor, 0 = non-poor)
*   Controls                           : sex_id_x (0 = women, 1 = men), age_id_x,
*                                        marr_x, edu_x, work_id_x, hker_id_x,
*                                        hhsize_x
*   Household income quintile          : hhi_q_x (imputation predictor and
*                                        sensitivity analysis)

********************************************************************************
* 1. Analytic sample
********************************************************************************
use "$data/Friends_long.dta", clear

* Drop observations with missing poverty status (44 observations)
keep if pov_x != .

* Keep respondents observed in both waves (44 observations dropped)
bysort PPID: egen waves = count(panel_x)
keep if waves == 2
drop waves

* Drop observations with missing age or marital status (2 observations)
drop if age_id_x == .
drop if marr_x == .

* Number of friends in quintiles
xtile p5c_x_n = p5c_x, nq(5)

* Internal consistency of the three support items (Cronbach's alpha)
alpha s7_1_x s7_2_x s7_3_x

* Keep a copy of the analytic sample for the descriptive statistics (section 8)
tempfile analytic
save `analytic'

********************************************************************************
* 2. Multiple imputation (20 imputations, chained equations)
********************************************************************************
mi set mlong
mi register imputed s7_1_x s7_2_x s7_3_x p5cii_x p5ciii_x div_x
mi register regular p5c_x_n sex_id_x edu_x work_id_x hhi_q_x hker_id_x hhsize_x pov_60_x

mi impute chained (ologit, augment) s7_1_x s7_2_x s7_3_x p5cii_x p5ciii_x div_x ///
    = p5c_x_n sex_id_x edu_x work_id_x hhi_q_x hker_id_x hhsize_x pov_60_x, ///
    add(20) rseed(123)

encode PPID, gen(PPID_num)
mi xtset PPID_num panel_x

* Covariates shared by the models
local network  p5c_x_n p5cii_x p5ciii_x div_x
local controls age_id_x marr_x edu_x work_id_x hker_id_x hhsize_x

********************************************************************************
* 3. Random-effects models, full sample
********************************************************************************
* m1_1 = daily living, m7_1 = information, m13_1 = financial support
local k = 0
foreach name in m1_1 m7_1 m13_1 {
    local ++k
    mi estimate, post: xtreg s7_`k'_x `network' pov_60_x sex_id_x `controls', ///
        re vce(cluster PPID_num)
    est store `name'
}

esttab m1_1 m7_1 m13_1 using "$out/models_full_sample.rtf", replace ///
    se b(%9.3f) star(* 0.05 ** 0.01 *** 0.001) title("Full sample")

********************************************************************************
* 4. Interaction models: network characteristics x poverty, by gender
********************************************************************************
* Stored as i<outcome>_<n>: n = 1/2 number of friends (women/men),
* 3/4 homogeneity, 5/6 highest status, 7/8 heterogeneity.
forvalues k = 1/3 {
    local n = 0
    foreach x of local network {
        * the network characteristic interacted with poverty, others as main effects
        local rhs : subinstr local network "`x'" "c.`x'##i.pov_60_x", word
        forvalues sex = 0/1 {
            local ++n
            mi estimate, post: xtreg s7_`k'_x `rhs' `controls' if sex_id_x == `sex', ///
                re vce(cluster PPID_num)
            est store i`k'_`n'
        }
    }
}

esttab i1_1 i1_2 i1_3 i1_4 i1_5 i1_6 i1_7 i1_8 using "$out/interactions_daily_living.rtf", replace ///
    se b(%9.3f) star(* 0.05 ** 0.01 *** 0.001) title("Daily Living Support interaction")
esttab i2_1 i2_2 i2_3 i2_4 i2_5 i2_6 i2_7 i2_8 using "$out/interactions_information.rtf", replace ///
    se b(%9.3f) star(* 0.05 ** 0.01 *** 0.001) title("Information Support interaction")
esttab i3_1 i3_2 i3_3 i3_4 i3_5 i3_6 i3_7 i3_8 using "$out/interactions_financial.rtf", replace ///
    se b(%9.3f) star(* 0.05 ** 0.01 *** 0.001) title("Financial Support interaction")

********************************************************************************
* 5. Models by gender and poverty status
********************************************************************************
* s1-s4 daily living, s5-s8 information, s9-s12 financial support; within each
* outcome: women non-poor, women poor, men non-poor, men poor.
local n = 0
forvalues k = 1/3 {
    forvalues sex = 0/1 {
        forvalues pov = 0/1 {
            local ++n
            mi estimate, post: xtreg s7_`k'_x `network' `controls' ///
                if pov_60_x == `pov' & sex_id_x == `sex', re vce(cluster PPID_num)
            est store s`n'
        }
    }
}

esttab s1 s2 s3 s4 using "$out/models_by_group_daily_living.rtf", replace ///
    b(%9.3f) se(%9.3f) star(* 0.05 ** 0.01 *** 0.001)
esttab s5 s6 s7 s8 using "$out/models_by_group_information.rtf", replace ///
    b(%9.3f) se(%9.3f) star(* 0.05 ** 0.01 *** 0.001)
esttab s9 s10 s11 s12 using "$out/models_by_group_financial.rtf", replace ///
    b(%9.3f) se(%9.3f) star(* 0.05 ** 0.01 *** 0.001)

********************************************************************************
* 6. Figure: coefficients of network characteristics
********************************************************************************
* Rows, top to bottom: number of friends, homogeneity, friends' highest status,
* heterogeneity. Blue triangles: full sample; black circles: non-poor;
* red diamonds: poor. Bars: 95% confidence intervals.
local cp horizontal xline(0) xlabel(-0.2(0.1)0.2) ylabel("", notick)
local np msymbol(C) lpattern(dash) mcolor(black) lcolor(black) ciopts(lcolor(black)) label("Non-poor")
local po msymbol(D) mcolor(red) lcolor(red) ciopts(lcolor(red)) label("Poor")

local outcome1 "Daily living support"
local outcome2 "Information support"
local outcome3 "Financial support"
local full  m1_1 m7_1 m13_1
local lfull a d g
local lwom  b e h
local lmen  c f i

forvalues k = 1/3 {
    local m  : word `k' of `full'
    local lf : word `k' of `lfull'
    local lw : word `k' of `lwom'
    local lm : word `k' of `lmen'
    local s0 = 4*(`k'-1)          // s1, s5, s9 = first model of this outcome

    coefplot `m', keep(`network') `cp' ///
        msymbol(T) mcolor(blue) lcolor(blue) ciopts(lcolor(blue)) ///
        title("`lf'. `outcome`k'' (Full sample)", size(small)) name(g1_`k', replace)

    coefplot (s`=`s0'+1', keep(`network') `np') (s`=`s0'+2', keep(`network') `po'), ///
        `cp' legend(off) title("`lw'. `outcome`k'' (Women)", size(small)) name(g2_`k', replace)

    coefplot (s`=`s0'+3', keep(`network') `np') (s`=`s0'+4', keep(`network') `po'), ///
        `cp' legend(off) title("`lm'. `outcome`k'' (Men)", size(small)) name(g3_`k', replace)
}

graph combine g1_1 g2_1 g3_1 g1_2 g2_2 g3_2 g1_3 g2_3 g3_3, rows(3) name(fig_coef, replace)
graph export "$out/figure_coefficients.png", width(2400) replace

********************************************************************************
* 7. Sensitivity analysis: household income instead of poverty status
********************************************************************************
* Full sample: m1_3 daily living, m7_3 information, m13_3 financial support
local k = 0
foreach name in m1_3 m7_3 m13_3 {
    local ++k
    mi estimate, post: xtreg s7_`k'_x `network' hhi_q_x sex_id_x `controls', ///
        re vce(cluster PPID_num)
    est store `name'
}

* Network characteristic x household income, by gender (same numbering as in
* section 4); sd = daily living, si = information, sf = financial support
local k = 0
foreach p in sd si sf {
    local ++k
    local n = 0
    foreach x of local network {
        local rhs : subinstr local network "`x'" "c.`x'##c.hhi_q_x", word
        forvalues sex = 0/1 {
            local ++n
            mi estimate, post: xtreg s7_`k'_x `rhs' `controls' if sex_id_x == `sex', ///
                re vce(cluster PPID_num)
            est store `p'`n'
        }
    }
}

esttab m1_3 m7_3 m13_3 using "$out/sensitivity_full_sample.rtf", ///
    b(%9.3f) se(%9.3f) star(* 0.05 ** 0.01 *** 0.001) replace
esttab sd1 sd2 sd3 sd4 sd5 sd6 sd7 sd8 using "$out/sensitivity_daily_living.rtf", ///
    b(%9.3f) se(%9.3f) star(* 0.05 ** 0.01 *** 0.001) replace
esttab si1 si2 si3 si4 si5 si6 si7 si8 using "$out/sensitivity_information.rtf", ///
    b(%9.3f) se(%9.3f) star(* 0.05 ** 0.01 *** 0.001) replace
esttab sf1 sf2 sf3 sf4 sf5 sf6 sf7 sf8 using "$out/sensitivity_financial.rtf", ///
    b(%9.3f) se(%9.3f) star(* 0.05 ** 0.01 *** 0.001) replace

* Lowest household-income quintile, by gender: s<outcome>_1 women, s<outcome>_2 men
forvalues k = 1/3 {
    forvalues sex = 0/1 {
        mi estimate, post: xtreg s7_`k'_x `network' `controls' ///
            if hhi_q_x == 1 & sex_id_x == `sex', re vce(cluster PPID_num)
        est store s`k'_`=`sex'+1'
    }
}

esttab s1_1 s1_2 s2_1 s2_2 s3_1 s3_2 using "$out/sensitivity_lowest_income_by_gender.rtf", ///
    se b(%9.3f) star(* 0.05 ** 0.01 *** 0.001) replace

********************************************************************************
* 8. Descriptive statistics and descriptive figures (observed, non-imputed data)
********************************************************************************
use `analytic', clear

* Groups in the order of the descriptive table
local g1 "pov_60_x == 1 & sex_id_x == 1"    // men, poor
local g2 "pov_60_x == 1 & sex_id_x == 0"    // women, poor
local g3 "pov_60_x == 0 & sex_id_x == 1"    // men, non-poor
local g4 "pov_60_x == 0 & sex_id_x == 0"    // women, non-poor

* Continuous and ordinal variables: mean and standard deviation
foreach v in s7_1_x s7_2_x s7_3_x p5c_x_n p5cii_x p5ciii_x div_x age_id_x hhsize_x {
    display as text _n "==== `v': all ===="
    mean `v'
    estat sd
    forvalues g = 1/4 {
        display as text _n "==== `v': `g`g'' ===="
        mean `v' if `g`g''
        estat sd
    }
}

* Categorical variables: frequencies
foreach v in marr_x edu_x work_id_x hker_id_x {
    display as text _n "==== `v': all ===="
    tab `v'
    forvalues g = 1/4 {
        display as text _n "==== `v': `g`g'' ===="
        tab `v' if `g`g''
    }
}

* Means (+/- 1 standard error) by poverty status and gender
set scheme s1color

capture program drop descplot
program define descplot
    syntax varname, title(string asis) name(name) [ylab(string)]
    preserve
    collapse (mean) m = `varlist' (semean) se = `varlist', by(sex_id_x pov_60_x)
    generate upper = m + se
    generate lower = m - se
    twoway ///
        (rcap    upper lower pov_60_x if sex_id_x == 1, lcolor(dkblue)) ///
        (scatter m           pov_60_x if sex_id_x == 1, mcolor(dkblue)    msymbol(circle)   msize(large)) ///
        (rcap    upper lower pov_60_x if sex_id_x == 0, lcolor(cranberry)) ///
        (scatter m           pov_60_x if sex_id_x == 0, mcolor(cranberry) msymbol(triangle) msize(large)), ///
        title(`title', size(small)) xtitle("") ytitle("") ///
        xlabel(0 "Non-poor" 1 "Poor") ///
        ylabel(`ylab', labsize(small) labstyle(heading) labgap(2)) ///
        plotregion(style(none)) graphregion(color(white)) ///
        legend(off) name(`name', replace)
    restore
end

descplot p5c_x_n,  title("Number of Friends (Quantiles)") name(g1)
descplot p5cii_x,  title("Homogeneity")            name(g2) ylab(2(0.5)3.5)
descplot p5ciii_x, title("Friends' Highest Status") name(g3) ylab(6(0.5)7.5)
descplot div_x,    title("Heterogeneity")          name(g4)
descplot s7_1_x,   title("Daily Living Support")   name(g5) ylab(1.5(0.5)3)
descplot s7_2_x,   title("Information Support")    name(g6) ylab(1.5(0.5)3)
descplot s7_3_x,   title("Financial Support")      name(g7) ylab(1.5(0.5)3)

* Men: dark blue circles; women: red triangles.

* Social network characteristics (2 x 2)
graph combine g1 g2 g3 g4, cols(2) imargin(small) graphregion(color(white)) ///
    xsize(10) ysize(7) name(fig_desc_network, replace)
graph export "$out/figure_descriptive_network.png", width(2400) replace

* Social support
graph combine g5 g6 g7, cols(2) imargin(small) graphregion(color(white)) ///
    xsize(10) ysize(7) name(fig_desc_support, replace)
graph export "$out/figure_descriptive_support.png", width(2400) replace

log close
