%%
%% Copyright 2007-2024 Elsevier Ltd
%%
%% This file is part of the 'Elsarticle Bundle'.
%% ---------------------------------------------
%%
%% It may be distributed under the conditions of the LaTeX Project Public
%% License, either version 1.3 of this license or (at your option) any
%% later version.  The latest version of this license is in
%%    http://www.latex-project.org/lppl.txt
%% and version 1.3 or later is part of all distributions of LaTeX
%% version 1999/12/01 or later.
%%
%% The list of all files belonging to the 'Elsarticle Bundle' is
%% given in the file `manifest.txt'.
%%
%% Template article for Elsevier's document class `elsarticle'
%% with numbered style bibliographic references
%% SP 2008/03/01
%% $Id: elsarticle-template-num.tex 249 2024-04-06 10:51:24Z rishi $
%%
\documentclass[preprint,12pt,authoryear]{elsarticle}

%% Use the option review to obtain double line spacing
%% \documentclass[authoryear,preprint,review,12pt]{elsarticle}

%% Use the options 1p,twocolumn; 3p; 3p,twocolumn; 5p; or 5p,twocolumn
%% for a journal layout:
%% \documentclass[final,1p,times]{elsarticle}
%% \documentclass[final,1p,times,twocolumn]{elsarticle}
%% \documentclass[final,3p,times]{elsarticle}
%% \documentclass[final,3p,times,twocolumn]{elsarticle}
%% \documentclass[final,5p,times]{elsarticle}
%% \documentclass[final,5p,times,twocolumn]{elsarticle}

%% For including figures, graphicx.sty has been loaded in
%% elsarticle.cls. If you prefer to use the old commands
%% please give \usepackage{epsfig}

%% The amssymb package provides various useful mathematical symbols
\usepackage{amssymb}
%% The amsmath package provides various useful equation environments.
\usepackage{amsmath}
\usepackage{float}
\usepackage{url}
\usepackage{hyperref}
\hypersetup{colorlinks=true, linkcolor=blue, citecolor=blue, urlcolor=blue}
%% The amsthm package provides extended theorem environments
%% \usepackage{amsthm}

%% The lineno packages adds line numbers. Start line numbering with
%% \begin{linenumbers}, end it with \end{linenumbers}. Or switch it on
%% for the whole article with \linenumbers.
%% \usepackage{lineno}

\journal{Public Health}

\begin{document}

\begin{frontmatter}

%% Anonymized manuscript: author details are on the separate title page.

\title{First estimates of the Gender Inequality Index for Greenland, 2008--2023}

%% Abstract
\begin{abstract}
\textbf{Objectives:} The Gender Inequality Index (GII) developed by the United Nations Development Programme (UNDP) has not been calculated for Greenland, and previous research has instead assigned it Denmark's value. This study constructs the first GII for Greenland for 2008--2023 and compares it with those of the eight member states of the Arctic Council and of other high-income countries.

\vspace{1mm}

\noindent \textbf{Study design:} Descriptive analysis of national register and administrative data, 2008--2023.

\vspace{1mm}

\noindent \textbf{Methods:} UNDP's aggregation procedure is applied using the closest available indicators for Greenland, with Bayesian generalized additive modeling used to stabilize the maternal mortality ratio (MMR).

\vspace{1mm}

\noindent \textbf{Results:} Greenland's GII changed little, from 0.273 in 2008 to 0.264 in 2023, while the index fell substantially in all eight Arctic comparators. Greenland's rank among 53 high-income countries, ordered from lowest to highest GII, worsened from 41st to 50th. The adolescent birth rate fell from 51 to 27 births per 1,000 women aged 15--19, and the female-to-male employment ratio rose from 0.92 to 0.99. However, the estimated MMR rose (posterior probability of an increase 0.82), while women's share of parliamentary seats fell from 38.7\% to 29.0\%. In 2023, its estimated MMR and adolescent birth rate were 41 and 27, against high-income medians of 7 and 6.

\vspace{1mm} 

\noindent \textbf{Conclusions:} Greenland's gap relative to the Arctic Council states and other high-income countries lies primarily in reproductive health. Even complete parity in employment and parliamentary representation would leave its GII well above those of the comparators. Denmark's GII is therefore not a valid proxy for Greenland.
\end{abstract}

%%Graphical abstract (optional for this journal; not used)
%\begin{graphicalabstract}
%\includegraphics{grabs}
%\end{graphicalabstract}

%%Research highlights (not required by this journal; not used)
%\begin{highlights}
%\item Research highlight 1
%\item Research highlight 2
%\end{highlights}

%% Keywords
\begin{keyword}
%% keywords here, in the form: keyword \sep keyword
Gender equality \sep Greenland \sep Maternal mortality \sep Adolescent fertility \sep Arctic
\end{keyword}

\end{frontmatter}

%% Add \usepackage{lineno} before \begin{document} and uncomment
%% following line to enable line numbers
%% \linenumbers

%% main text
%%

\section{Introduction}
\label{sec:introduction}

The Gender Inequality Index (GII) of the United Nations Development Programme (UNDP) measures women's disadvantage in reproductive health, empowerment, and the labor market \citep{undp2025}. The index is a composite of five indicators, with a range of 0 (women and men fare equally) to 1 (maximum inequality). Because every country is scored with the same indicators and rules, countries can be compared with one another and followed over time. Two of the indicators, the maternal mortality ratio (MMR) and the adolescent birth rate (ABR), are also Sustainable Development Goal indicators \citep{unstats2026sdg}, which ties the index to global public health monitoring. Within the Arctic, a report for the Arctic Council notes a paucity of data for analysis and comparison and recommends a gender empowerment index across Arctic jurisdictions \citep{gea2021}.

However, UNDP does not report a GII for Greenland, a self-governing country within the Kingdom of Denmark. A cross-national study of adolescent health instead assigned Greenland Denmark's GII \citep{heinz2020}, which treats gender inequality in Greenland as equal to that in Denmark. As a result, it remains unclear how gender inequality in Greenland compares with that in other Arctic and high-income countries and how it has developed over time. This matters since Greenland adopted a new act on equality and anti-discrimination in 2024 \citep{act2024}, and the index provides a baseline against which later progress can be assessed.

This paper constructs the first GII for Greenland for 2008--2023 by applying UNDP's aggregation procedure to the closest available indicators. It compares the index with those of the eight member states of the Arctic Council and of other high-income countries, and examines the component indicators that shape Greenland's position.

\section{Methods}
\label{sec:methods}

\subsection{Study design and data sources}
\label{subsec:data}

This is a descriptive analysis of the GII for Greenland and the eight member states of the Arctic Council (Canada, Denmark, Finland, Iceland, Norway, the Russian Federation, Sweden, and the United States) from 2008 to 2023. For the comparators, I use UNDP's published GII and component indicators \citep{undp2025data}. Because five of these states are among the most equal countries in the world, I also use the median of a reference group of high-income countries. The group consists of the 52 countries that the World Bank classified as high income for 2023 and for which UNDP published a GII in both 2008 and 2023 (see repository). The World Bank classified Greenland as high income in every year of the study period. The indicators for Greenland come from Statistics Greenland and the Greenlandic parliament (Inatsisartut), and the repository lists each source. Two indicators depart from UNDP's definitions because matching series are not available. Educational attainment is the share aged 16--74 with at least lower secondary education, rather than secondary attainment at ages 25 and older. The available attainment data do not distinguish individuals below lower secondary education, so I assign 100\% to both sexes, which imposes parity in this component. Labor market participation is the employment rate at ages 15 and older, linked across a change of method in 2016, rather than the labor force participation rate. Official seat shares are available only for election years, so I reconstruct the female share of the 31 elected mandates on 31 December of each year, counting members on leave rather than their temporary substitutes, since the mandate, and thus the seat, remains theirs.

\subsection{Maternal mortality ratio}
\label{subsec:mmr}

Greenland's vital registration recorded 11 maternal deaths among 39,180 live births between 1983 and 2023. To recover the underlying trend from such sparse counts, I estimate the MMR with the Bayesian generalized additive model developed by \citet{beadle2026}. The model treats each annual ratio as a noisy measurement of a smooth trajectory. Its priors are calibrated on World Health Organization estimates for six small high-income states that, like Greenland, are geographically isolated or depend on a larger neighbor for specialized care \citep{who2025}. The posterior mean for each year enters the index, and the 80\% credible intervals (CIs) for the GII reflect uncertainty in the MMR alone. Because the GII rises monotonically with the MMR, these CIs are obtained by entering the bounds of the MMR's CI. Adapting a threshold used in disease mapping by \citet{richardson2004}, I treat a posterior probability (Pr) of an increase above 0.8 as evidence of an increase, as an exploratory criterion rather than a test.

\subsection{Statistical analysis}
\label{subsec:analysis}

I compute the GII following UNDP's technical notes so that the results can be compared with published estimates \citep{undp2025}. Applied to UNDP's own component data, this implementation reproduces the published index to within 0.0005 for all eight comparators in every year. To identify the indicators behind Greenland's position, I compare each component with those of the comparators and the high-income median. I also recompute Greenland's 2023 GII with the MMR held at its 2008 level, and with complete parity in employment and parliamentary representation. The repository reports the model specification, convergence diagnostics, and sensitivity analyses.

\section{Results}
\label{sec:results}

Overall, I find that Greenland's GII changed little over the period, from 0.273 (80\% CI 0.228--0.302) in 2008 to 0.264 (0.197--0.299) in 2023 (Table~\ref{tab:gii}, panel A). The comparators, in contrast, improved considerably, and the five Nordic countries reached values between 0.003 and 0.024 by 2023. Only Russia began the period above Greenland, and from 2009 onward Greenland had the highest value of the nine countries in every year. From 2016 onward, even the lower bound of its CI exceeded every Arctic comparator value. In 2023, Russia and the United States followed at some distance, both at 0.169. Ranked from lowest to highest GII among the 52 high-income countries and Greenland, Greenland was 41st in 2008 and 50th in 2023 (42nd--51st at the bounds of its CI), as the median of the reference group fell from 0.175 to 0.078.

Reproductive health accounts for most of this gap. Greenland had the highest ABR and the highest estimated MMR of the nine countries in both 2008 and 2023, and in 2023 both far exceeded the high-income medians of 6 births per 1,000 women aged 15--19 and 7 deaths per 100,000 live births. The two indicators, however, moved in opposite directions. The ABR nearly halved, from 51 to 27, although it remained about twice the highest comparator value of 13. The estimated MMR, in contrast, rose from 29 (16--41) to 41 (17--65) deaths per 100,000 live births, twice the figure for the United States and three times that for Russia. The posterior probability of an increase was 0.82, although substantial uncertainty remains around the trend. Because the GII combines the two indicators multiplicatively, the estimated rise in the MMR offset part of the gain from lower adolescent fertility. Holding the MMR at its 2008 level would have reduced Greenland's 2023 GII from 0.264 to 0.235.

The remaining components also moved in opposite directions. The female-to-male employment ratio rose from 0.92 to 0.99. Because employment excludes job seekers, this ratio is not directly comparable with the ratios of labor force participation for the other countries. Women held 12 of the 31 parliamentary seats at the end of 2008 but only 9 at the end of 2023. Over the same period, the female share rose in every comparator except Sweden, so Greenland dropped from third to seventh place. Among the 53 high-income countries, its rank on this indicator fell from 4th to 28th. Educational attainment, finally, was nearly equal for women and men in every comparator and set equal by construction in Greenland.

\begin{table}[H]
\caption{Gender Inequality Index and its component indicators for Greenland, 2008--2023, and for the Arctic Council states and high-income countries, 2008 and 2023.}\label{tab:gii}
\scriptsize
\setlength{\tabcolsep}{3pt}
\renewcommand{\arraystretch}{0.88}
\begin{tabular*}{\textwidth}{@{\extracolsep{\fill}}lcccccccc@{}}
\multicolumn{9}{@{}l}{\textit{Panel A. Greenland, 2008--2023}} \\[2pt]
\hline
 & & & & & & Arctic & High-income & Rank of \\
Year & GII & MMR & ABR & Seats (\%) & Labor & maximum$^{c}$ & median & Greenland$^{b}$ \\
\hline
2008 & 0.273 (0.228--0.302) & 29 (16--41) & 51 & 38.7 & 0.92 & 0.285 & 0.175 & 41 \\
2009 & 0.292 (0.247--0.320) & 29 (17--42) & 64 & 38.7 & 0.93 & 0.286 & 0.164 & 43 \\
2010 & 0.275 (0.231--0.304) & 30 (17--44) & 51 & 38.7 & 0.94 & 0.274 & 0.158 & 43 \\
2011 & 0.260 (0.215--0.288) & 31 (18--45) & 41 & 38.7 & 0.96 & 0.258 & 0.147 & 43 \\
2012 & 0.260 (0.214--0.289) & 32 (18--46) & 39 & 38.7 & 0.94 & 0.242 & 0.142 & 43 \\
2013 & 0.267 (0.221--0.296) & 33 (18--48) & 40 & 35.5 & 0.96 & 0.231 & 0.142 & 43 \\
2014 & 0.257 (0.211--0.287) & 34 (19--49) & 40 & 45.2 & 0.96 & 0.221 & 0.137 & 41 \\
2015 & 0.257 (0.210--0.287) & 35 (19--51) & 37 & 41.9 & 0.94 & 0.217 & 0.128 & 41 \\
2016 & 0.273 (0.223--0.303) & 36 (19--52) & 42 & 38.7 & 0.94 & 0.214 & 0.125 & 43 \\
2017 & 0.267 (0.217--0.298) & 36 (19--54) & 38 & 38.7 & 0.95 & 0.210 & 0.113 & 47 \\
2018 & 0.271 (0.218--0.303) & 37 (19--56) & 37 & 35.5 & 0.96 & 0.195 & 0.107 & 48 \\
2019 & 0.267 (0.213--0.299) & 38 (19--58) & 37 & 38.7 & 0.97 & 0.191 & 0.101 & 49 \\
2020 & 0.265 (0.208--0.298) & 39 (19--59) & 35 & 38.7 & 0.97 & 0.181 & 0.085 & 49 \\
2021 & 0.269 (0.208--0.303) & 40 (18--61) & 32 & 32.3 & 0.97 & 0.179 & 0.081 & 50 \\
2022 & 0.256 (0.193--0.291) & 41 (18--63) & 27 & 32.3 & 0.98 & 0.173 & 0.078 & 49 \\
2023 & 0.264 (0.197--0.299) & 41 (17--65) & 27 & 29.0 & 0.99 & 0.169 & 0.078 & 50 \\
\hline
\end{tabular*}

\vspace{1ex}
\begin{tabular*}{\textwidth}{@{\extracolsep{\fill}}llcccccc@{}}
\multicolumn{8}{@{}l}{\textit{Panel B. Arctic Council states and high-income countries, 2008 and 2023}} \\[2pt]
\hline
 & Year & GII & MMR & ABR & Seats (\%) & Education & Labor \\
\hline
Canada & 2008 & 0.146 & 13 & 14 & 24.9 & 0.99 & 0.86 \\
 & 2023 & 0.052 & 11 & 5 & 35.8 & 1.00 & 0.88 \\
Denmark & 2008 & 0.054 & 7 & 6 & 38.0 & 1.03 & 0.85 \\
 & 2023 & 0.003 & 5 & 1 & 43.6 & 0.98 & 0.88 \\
Finland & 2008 & 0.073 & 7 & 9 & 41.5 & 0.97 & 0.87 \\
 & 2023 & 0.021 & 8 & 3 & 46.0 & 1.00 & 0.92 \\
Iceland & 2008 & 0.112 & 3 & 14 & 33.3 & 0.99 & 0.89 \\
 & 2023 & 0.024 & 3 & 3 & 47.6 & 1.00 & 0.89 \\
Norway & 2008 & 0.079 & 5 & 9 & 36.1 & 1.00 & 0.92 \\
 & 2023 & 0.004 & 2 & 1 & 46.2 & 0.97 & 0.90 \\
Russian Federation & 2008 & 0.285 & 19 & 32 & 11.5 & 0.98 & 0.85 \\
 & 2023 & 0.169 & 14 & 13 & 17.8 & 1.00 & 0.80 \\
Sweden & 2008 & 0.048 & 5 & 6 & 47.0 & 0.99 & 0.88 \\
 & 2023 & 0.007 & 5 & 2 & 46.4 & 1.01 & 0.91 \\
United States & 2008 & 0.255 & 14 & 40 & 17.0 & 1.00 & 0.82 \\
 & 2023 & 0.169 & 21 & 13 & 28.2 & 1.00 & 0.84 \\[3pt]
\multicolumn{8}{@{}l}{\textit{High-income countries}} \\
Median & 2008 & 0.175 & 9 & 14 & 19.6 & 0.97 & 0.77 \\
 & 2023 & 0.078 & 7 & 6 & 30.3 & 0.99 & 0.84 \\
Interquartile range$^{a}$ & 2008 & 0.120--0.264 & 6--15 & 9--24 & 13.7--27.5 & 0.93--1.00 & 0.70--0.81 \\
 & 2023 & 0.042--0.179 & 5--14 & 3--11 & 22.8--37.3 & 0.97--1.00 & 0.76--0.88 \\
Rank of Greenland$^{b}$ & 2008 & 41 & 49 & 50 & 4 & -- & -- \\
 & 2023 & 50 & 50 & 48 & 28 & -- & -- \\
\hline
\end{tabular*}

\vspace{0.5ex}
\noindent Note: MMR is maternal deaths per 100,000 live births, ABR is births per 1,000 women aged 15--19, and Seats is the female share of parliamentary seats. Education and Labor are female-to-male ratios of secondary attainment and labor force participation. For Greenland, Labor is the ratio of employment rates, and education, set to 100\% for both sexes, has a ratio of 1.00 in every year (see Section~\ref{subsec:data}). Greenland's MMR is the posterior mean and its GII is computed from that mean, with 80\% CIs in parentheses. The GII sets MMR values below 10 to 10, following UNDP's procedure. The high-income rows cover the 52 countries, excluding Greenland, that the World Bank classified as high income for 2023 and for which UNDP published a GII in 2008 and 2023. $^{a}$25th to 75th percentile. $^{b}$Among the 53 high-income countries including Greenland, from 1 (lowest GII, MMR, and ABR, and highest female share of seats) to 53, and not given for education and labor, where Greenland's indicators are defined differently. $^{c}$Highest GII among the eight Arctic Council states, that of the Russian Federation or the United States in every year. Source: Author's calculations and \citet{undp2025data}.
\end{table}

\section{Discussion}
\label{sec:discussion}

Behind Greenland's stagnant index lie opposing developments in its components. Women approached parity with men in employment and adolescent fertility fell sharply, but these gains were offset by an estimated rise in the MMR and fewer women in parliament. Over the same period, the index fell substantially in every Arctic neighbor and across high-income countries generally. Denmark, which had the lowest value of the nine countries in 2023, is a poor proxy for Greenland, and substituting its GII \citep{heinz2020} conceals most of the inequality that the index measures in Greenland.

Greenland's higher GII is therefore driven chiefly by the reproductive health dimension. Unlike empowerment and the labor market, this dimension has no male counterpart and measures how far women's reproductive health lies from norms of few maternal deaths and few adolescent pregnancies \citep{undp2025}. Greenland's position thus reflects high maternal mortality and adolescent fertility rather than a difference between women and men. Even with complete parity in employment and parliamentary representation, its 2023 GII would be 0.234, well above the next highest Arctic value of 0.169 and the high-income median of 0.078. Because the index combines the MMR and the ABR multiplicatively, progress in one can be offset by a setback in the other, as happened over this period. The estimates require only published aggregate data, so they can be updated for monitoring under the new act and extended to other Arctic populations where comparable data are available. Monitoring the education dimension, however, requires attainment data that distinguish levels below lower secondary education.

\subsection{Limitations}
\label{subsec:limitations}

Several limitations apply to this analysis. First, the MMR is uncertain. Greenland's position is robust to the uncertainty in its level, since only an MMR below 12 would bring its 2023 GII down to the next highest value (see repository). The trend is less certain, since the probability of an increase only just exceeds 0.8. The comparators' MMRs are also model estimates by WHO and other international agencies \citep{undp2025}, so the comparison of levels is approximate. Second, the comparators' indices are national averages dominated by populations outside the Arctic, while Greenland's index describes an Arctic population on its own. Estimates for the comparators' Arctic regions could narrow the gap, but comparable regional data are scarce \citep{gea2021}. Third, the two substituted indicators limit comparability. The employment rate excludes job seekers, and the education indicator imposes parity by construction and therefore cannot register the female advantage in tertiary attainment (see repository). Finally, the GII omits violence, a central aspect of gender inequality. This matters in Greenland, where 25\% of women and 6\% of men reported lifetime sexual abuse in a national survey in 1993--94 \citep{curtis2002}.

\subsection{Conclusion}
\label{subsec:conclusion}

Greenland's limited progress on the GII does not reflect a general absence of change. Gains in employment and adolescent fertility were offset elsewhere, and a persistent disadvantage in reproductive health kept the index well above those of its Arctic neighbors and most high-income countries. Within this index, closing that gap depends mainly on reducing maternal mortality and adolescent fertility.

\section*{Acknowledgements}

[Omitted for review.]
%I thank Rikke Østergaard for contributing to this work.

\section*{Ethical approval}

None required, as the study used published aggregate data.

\section*{Data availability statement}

The data and code needed to reproduce all results, together with the additional results referred to as ``see repository'', are available at [anonymized repository link].

\section*{Funding}

This research did not receive any specific grant from funding agencies in the public, commercial, or not-for-profit sectors.

\section*{Declaration of competing interest}

The author declares no known competing financial interests or personal relationships that could have appeared to influence the work reported in this paper.

\section*{Declaration of Generative AI and AI-assisted technologies in the writing process}

During the preparation of this work the author used Claude (Anthropic) and ChatGPT (OpenAI) in order to improve the language of the manuscript and to assist with code review. After using these tools, the author reviewed and edited the content as needed and takes full responsibility for the content of the publication.

%% If you have bib database file and want bibtex to generate the
%% bibitems, please use
%%
\bibliographystyle{elsarticle-harv}
\bibliography{refs}

\end{document}

\endinput
%%
%% End of file `elsarticle-template-num.tex'.