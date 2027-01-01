---
title: BioStatFlow
summary: 
authors:
    - Daniel Jacob
date: 2027-01-01
some_url:
---

# Home

<style>.md-typeset h1 {display: none;} .md-nav__item {font-size: medium}</style>

![](images/image002.jpg)
<center>
<h2 style="color: darkviolet;">Statistical Analysis Workflow for OMICS Data</h2>
</center>
<center>
<a href="images/image004.jpg" data-lightbox="fig1"><img src="images/image004.jpg" width="400px"></a><br>
</center>


### Introduction

BioStatFlow is a web application for analyse "OMICS" Data with statistical methods. It deals with the analysis of data generated from an experiment.
 
Typically, an experiment is organized to ensure that the right type of data is available to answer the questions of interest as clearly and efficiently as possible. This process is called [experimental design][1]{:target="_blank"}. The specific questions that the experiment is intended to answer must be clearly identified before carrying out the experiment. In particular, this implies the choice of [experimental factors][2]{:target="_blank"}. A factor of an experiment is a controlled independent variable; a variable whose levels are set by the experimenter. Treatments (control vs. stress), genotype (WT vs. mutant), the course of time (development stages) or even tissues, are typical factors of experiments. Each OMICS approach also implies dependent variables or simply called variables (in statistics: individual measurable properties) that can be either of interest such as genes, proteins, metabolites, or related to the analytical techniques such as spots on 2D-gel, m/z - retention time, NMR chemical shifts ... 

<center>
<img src="images/start/image012.jpg" width="450px">
</center>

OMICS experiments yield large amounts of data, too much to be interpretable by eye. A combination of Multivariate and Univariate data analyses are therefore essential to extract and visualize the information of interest. So, biologists need to gain basic knowledge about the statistics employed to critically contribute to and evaluate protocols and their experimental results. But it also requires useful, fast and easy statistical tools on-line for who is not an expert. It is why BioStatFlow has been developed to meet this need.


### Purposes of BioStatFlow


#### 1- Facilitate the access to statistical tools

The main goal of BioStatFlow is to facilitate the access to statistical tools for biologists that are not specialists. It has been designed to execute statistical analyses sequentially, i.e. a linear chain of statistical processing, so-called workflow in BioStatFlow. From a set of use cases identified (mainly around proteomics and metabolomics for the default workflow, see [[references|References]]), BioStatFlow is based on the typical workflow as shown below:

<center>
<img src="images/main/image1.png" width="450px">
</center>

A set of analysis is first proposed as a static sequence in order to normalize the dataset. At this stage, users have to follow the order of the sequence. Because of experimental issues in the technical equipment, the levels of some analytical variables cannot be determined or that different experiments need to be compared, missing value estimation and data scaling are helpful pre-processing steps. This is the default use case ([default workflow](default/start)). Then, users can choose any of additional methods depending on the dataset and the corresponding experimental design (i.e. factors), in order i) to visualize the whole data, ii) to reveal biomarkers, iii) to analyse interactions between factors, iv) to discriminate groups, and so on.
 
The entrance to each treatment takes the output of previous treatment.
 
If a treatment generates a data table (matrix) as an output, it will be used as input to the next step. Otherwise, if the treatment only generates results (texts and images) but does not change the input array, this latter will be directly taken as output.
 
Each treatment can be written as an R script (most common) or as a PERL script, embedding binary tools (like Matlab compiled scripts).
</columns>

#### 2 - Quickly implement

* BioStatFlow allows bioinformaticians to easily integrate a new method of statistical analysis in a workflow (see [Workflow and Statistical Analysis catalogs](catalog), and an example: [PCA](expca), or even create their own workflows.  Based on recent R packages, it allows bioinformaticians to quickly implement the new statistical methods, and therefore for biologists to access these ones.

#### 3 - Disseminate the results of statistical analyses

* BioStatFlow helps disseminate the results of statistical analyses by saving them in a persistent session so that they can be fully restored. One can thus provide the session identifier when publishing results, by communicating the URL based on the template "biostatflow.org/view/sessionID" (see [Session management](tutorial/session)).


[1]: http://en.wikipedia.org/wiki/Design_of_experiments
[2]: http://www.socialresearchmethods.net/kb/expfact.php
