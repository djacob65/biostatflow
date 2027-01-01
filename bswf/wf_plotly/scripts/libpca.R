##################################################
## R scripts for BioStatFlow
##
## Author: Daniel Jacob, djacob@bordeaux.inra.fr
## UMR 1332 BFP, INRA Villenave d'Ornon
##
## License: GNU GPL (>= 2)
###################################################

#-------------------------
# See for futur dev.
#-------------------------
#   https://github.com/DavideMassidda/parpca/blob/master/parallelPCA.R
#   http://www.chrisbilder.com/compstat/presentations/Xiaojuan/Presentation_bigmemory.pdf
#   https://cran.r-project.org/web/packages/bigpca/bigpca.pdf
#   http://www.rdatamining.com/examples/parallel-computing
#
# -- flashpcaR --
# See https://github.com/gabraham/flashpca/blob/master/flashpcaR/vignettes/flashpcaR.Rmd
# install.packages('devtools', repos='http://cran.rstudio.com')
# library('devtools')
# devtools::install_github('gabraham/flashpca/flashpcaR')
# library(flashpcaR)
# seed <- 1 # trunc(abs(sum(rnorm(10,1,0.2))))
# X <- as.matrix(matrix[2:dim(matrix)[2]]-1)
# ff <- flashpca( X, ndim = MAXVAR, stand = "sd", divisor = "n", maxiter = 1000, tol = 1e-04, seed = seed,
#       verbose = FALSE, do_loadings = TRUE, return_scale = TRUE)
#
# pc <- list(x=ff$projection, rotation=ff$loadings, sdev=sqrt(ff$values)) 
# colnames(pc$x) <- sapply(1:MAXVAR, function(x) { paste0('PC', x) } )
# colnames(pc$rotation) <- sapply(1:MAXVAR, function(x) { paste0('PC', x) } )
# rownames(pc$x) <- factors[,1]
# rownames(pc$rotation) <- colnames(matrix)[-1]

##########################################################################
## 3D PLOT with plot.ly                                                 ## 
##########################################################################

library(htmlwidgets)
library(plotly)

put_utf8_cars <- function(f)
{
    x <- readLines(f, encoding = "UTF-8", warn = FALSE)    
    for (code in c("25cf", "25cb", "25a0", "25a1", "25c6", "25c7", "274c", "2212")) {
      car <- intToUtf8(strtoi(code, 16L))
      x <- gsub(car, paste0("\\u", code), x, fixed = TRUE)
    }
    writeLines(x, f, useBytes = TRUE)
}

plot3D.scores <- function(Score, evnorm, fac=2, ps=2, PROCNAME='PCA', prefix='PC')
{
    MA <- as.data.frame(cbind( Score[, 1:3], factors[,c(1,fac)]))
    names(MA) <- c( 'C1','C2', 'C3', 'LABELS', 'fac' )
    colorp <- fac.colors[[fac]]
    p <- plot_ly(MA, x = ~C1, y = ~C2, z = ~C3, color = ~fac, text= ~LABELS, type="scatter3d", marker=list(size = 4*ps), colors = colorp ) %>%
       layout(scene = list(xaxis = list(title = sprintf("%s%d = %6.2f%%",prefix, 1, evnorm[1])),
                           yaxis = list(title = sprintf("%s%d = %6.2f%%",prefix, 2, evnorm[2])),
                           zaxis = list(title = sprintf("%s%d = %6.2f%%",prefix, 3, evnorm[3]))))

   OUTHTML <- sprintf("%s-3Dscores_F%d.html",PROCNAME,fac-1);
   htmlwidgets::saveWidget(as.widget(p), file = OUTHTML)
}

plot3D.loadings <- function(Loadings, evnorm, ps=2, PROCNAME='PCA', prefix='PC')
{
   if (assoc1==1 && dim(association)[1]>1) {
      Clusters <- association[order(association[,1]),2]
      L<-unique(Clusters)
      cols <- c( rainbow(length(L), s=0.85, v=0.7), 'lightgrey' )
      clusters <- rep('none', dim(Loadings)[1] )
      for (i in 1:length(L)) {
         SC <- association[association[,2] %in% L[i],1]
         clusters[ rownames(Loadings) %in% SC ] <- L[i]
      }

      MA <- as.data.frame( cbind( Loadings[, 1:3], clusters, rownames(Loadings) ) )
      names(MA) <- c( 'C1','C2', 'C3', 'clusters', 'LABELS' )

      p <- plot_ly(MA, x = ~C1, y = ~C2, z = ~C3, color = ~clusters, text= ~paste(clusters,'-',LABELS), 
         type="scatter3d", marker=list(size = 4*ps), colors = cols ) %>%
         layout(scene = list(xaxis = list(title = sprintf("%s%d = %6.2f%%",prefix, 1, evnorm[1])),
                             yaxis = list(title = sprintf("%s%d = %6.2f%%",prefix, 2, evnorm[2])),
                             zaxis = list(title = sprintf("%s%d = %6.2f%%",prefix, 3, evnorm[3]))))
   } else {

      MA <- as.data.frame( cbind( Loadings[, 1:3], sqrt(Loadings[, 1]^2+Loadings[, 2]^2+Loadings[, 3]^2), rownames(Loadings) ) )
      names(MA) <- c( 'C1','C2', 'C3', 'distance', 'LABELS' )

      p <- plot_ly(MA, x = ~C1, y = ~C2, z = ~C3, text= ~LABELS, type="scatter3d", 
         marker=list(size = 4*ps, color = ~distance, colorscale='Viridis', reversescale =T, showscale = TRUE )) %>% add_markers() %>%
         layout(scene = list(xaxis = list(title = sprintf("%s%d = %6.2f%%",prefix, 1, evnorm[1])),
                             yaxis = list(title = sprintf("%s%d = %6.2f%%",prefix, 2, evnorm[2])),
                             zaxis = list(title = sprintf("%s%d = %6.2f%%",prefix, 3, evnorm[3]))))
   }

   OUTHTML <- sprintf("%s-3Dloadings.html",PROCNAME);
   htmlwidgets::saveWidget(as.widget(p), file = OUTHTML)
}
