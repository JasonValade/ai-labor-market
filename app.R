library(shiny)
d <- read.csv("occupation_panel.csv", colClasses=c(family_code="character"))
d <- subset(d, analysis_status == "eligible")
m <- read.csv("model_comparison.csv")
stopifnot(!anyDuplicated(d$soc_code), !anyDuplicated(m$model_id),
          all(c("raw","common_skills","weighted_skills") %in% m$model_id))
families <- c("11"="Management","13"="Business & financial operations","15"="Computer & mathematical",
  "17"="Architecture & engineering","19"="Life, physical & social science","21"="Community & social service",
  "23"="Legal","25"="Education, training & library","27"="Arts, design, entertainment, sports & media",
  "29"="Healthcare practitioners & technical","31"="Healthcare support","33"="Protective service",
  "35"="Food preparation & serving","37"="Building & grounds maintenance","39"="Personal care & service",
  "41"="Sales","43"="Office & administrative support","45"="Farming, fishing & forestry",
  "47"="Construction & extraction","49"="Installation, maintenance & repair","51"="Production",
  "53"="Transportation & material moving")
d$family <- unname(families[d$family_code])
d$family[is.na(d$family)] <- d$family_code[is.na(d$family)]
d$score <- 100*d$exposure_beta
available <- sort(unique(d$family))
fmt_pct <- function(x) sprintf("%+.1f%%", x)
usd <- function(x) paste0("$",formatC(round(x), format="f", digits=0, big.mark=","))
estimate <- function(key) m[match(key,m$model_id), ]
kpi <- function(key, label) {
  q <- estimate(key)
  div(class="kpi", span(class="k-label",label),
      strong(fmt_pct(q$wage_pct)),
      span(class="k-detail",paste("95% CI:",fmt_pct(q$ci_low_pct),"to",fmt_pct(q$ci_high_pct))))
}
styles <- "
body{background:#f4f7f6;color:#142c31;font-family:system-ui,-apple-system,sans-serif}
.shell{max-width:1200px;margin:0 auto;padding:26px 24px 38px}
.hero{background:#11363a;color:#f5f9f7;border-radius:20px;padding:27px 32px;margin-bottom:20px}
.hero h1{font-size:clamp(29px,4.1vw,52px);margin:8px 0 12px;font-weight:750;letter-spacing:-.04em}
.hero p{font-size:16px;max-width:68ch;margin-bottom:3px;color:#d7e7e3}
.eyebrow{font-weight:750;font-size:12px;letter-spacing:.14em;text-transform:uppercase;color:#a5d9c6}
.kpis{display:grid;grid-template-columns:repeat(3,1fr);gap:14px;margin-bottom:24px}
.kpi,.panel-card{background:white;border:1px solid #d9e5e2;border-radius:14px;padding:16px 20px}
.k-label,.k-detail{display:block;color:#36545a}.kpi strong{display:block;font-size:29px;margin:4px 0}
.panel-card{margin:15px 0}.panel-card h2{font-size:23px;margin-top:0}.panel-card h3{font-size:18px}
.form-grid{display:grid;grid-template-columns:1.3fr 1fr 1fr;gap:12px;align-items:start}
.form-grid .shiny-input-container{width:100%}.muted{color:#486369}.table-wrap{overflow-x:auto}
.nav-tabs>li>a{color:#17494b;font-weight:650}
@media(max-width:740px){.shell{padding:14px 6px}.hero{padding:20px}.kpis,.form-grid{grid-template-columns:1fr}.kpis{gap:7px}.kpi strong{font-size:23px}}"
ui <- fluidPage(
  tags$head(tags$style(HTML(styles))),
  div(class="shell",
    div(class="hero",
      div(class="eyebrow","Labor market research / May 2025"),
      h1("AI exposure & U.S. wages"),
      p(paste("Higher-exposure occupations pay more in the raw data.",
              "After comparing similar occupations, the wage association is much smaller."))),
    div(class="kpis",
        kpi("raw","Unadjusted"),
        kpi("common_skills","Adjusted for preparation, family & skills"),
        kpi("weighted_skills","Same adjustments, employment-weighted")),
    p(class="muted","Estimates are per 10-point increase in the exposure score. Models describe association, not causation."),
    tabsetPanel(
      tabPanel("Model comparison",
        div(class="panel-card", h2("How the estimate changes"),
          radioButtons("sample", "Which comparison?", c("Adjustment sequence (744 jobs)"="matched",
            "Skills and weighting (722 jobs)"="common"), inline=TRUE),
          plotOutput("estimates", height="315px"),
          div(class="table-wrap",tableOutput("estimate_table")),
          p(class="muted",paste("The common-sample comparison holds the set of occupations fixed.",
            "Employment weighting gives larger occupations more influence; the outcome remains an occupation-level median.")))),
      tabPanel("Occupation explorer",
        div(class="panel-card",h2("Compare occupations"),
          div(class="form-grid",
            selectInput("family","Occupation family",choices=c("All families"="",available),selectize=TRUE),
            sliderInput("exposure","Exposure score range (0–100)",min=0,max=100,value=c(0,100),step=1),
            textInput("query","Find a job title or SOC code",placeholder="e.g., data scientist")),
          checkboxInput("log_scale","Logarithmic wage axis",value=TRUE),
          textOutput("sample_size"),
          plotOutput("scatter",height="330px",click="pick"),
          textOutput("selected"),
          h3("Highest exposure in the selection"),
          div(class="table-wrap",tableOutput("ranked")),
          downloadButton("download","Download filtered occupations"))),
      tabPanel("Methods & sources",
        div(class="panel-card",h2("How to read the study"),
          p("The unit of analysis is one U.S. occupation. The outcome is its national median annual wage, not a wage for an individual worker."),
          p("Exposure is a human-rated, weighted measure of how much an occupation’s tasks could be affected by large language models. It does not measure adoption or jobs lost."),
          p("Models regress log median wage on the exposure score. Job Zone describes preparation; occupation family uses the two-digit SOC group. Additional controls are O*NET importance ratings for critical thinking, mathematics, and writing."),
          p("Models report HC3 95% intervals. We matched exact O*NET parent codes only. Five of 830 detailed occupations did not have numeric annual wages; 81 others lacked an exact exposure match. A further 22 matched occupations lacked complete skill ratings. Results do not speak for excluded occupations."),
          tags$ul(
            tags$li(tags$a(href="https://www.bls.gov/oes/tables.htm","BLS Occupational Employment and Wage Statistics (May 2025)")),
            tags$li(tags$a(href="https://doi.org/10.1126/science.adj0998","Eloundou et al. (2024), GPTs are GPTs")),
            tags$li(tags$a(href="https://www.onetcenter.org/dictionary/30.0/text/job_zones.html","O*NET 30.0 Job Zones"),
                    " and ",tags$a(href="https://www.onetcenter.org/dictionary/30.0/text/skills.html","Skills"))))))
  )
)
server <- function(input,output,session) {
  model_rows <- reactive({
    which <- if (identical(input$sample,"common")) "common" else "matched"
    m[m$sample == which, , drop=FALSE]
  })
  output$estimates <- renderPlot({
    x <- model_rows()
    k <- rev(seq_len(nrow(x)))
    par(mar=c(4.0, min(16,max(11,grDevices::dev.size("in")[1]*2.1)), .8, .8), mgp=c(2.45,.8,0))
    plot(x$wage_pct,k,xlim=range(c(0,x$ci_low_pct,x$ci_high_pct)) + c(-.6,.6),
         ylim=c(.6,length(k)+.4),type="n",yaxt="n",xlab="Wage difference (%) per 10 exposure points",ylab="",bty="n")
    axis(2,at=k,labels=x$model,las=1,tick=FALSE,cex.axis=.76)
    abline(v=0,lty=2,col="#697e80")
    cols <- ifelse(x$weighting=="employment","#ac6428","#177d73")
    segments(x$ci_low_pct,k,x$ci_high_pct,k,col=cols,lwd=2.8)
    points(x$wage_pct,k,pch=19,col=cols,cex=1.2)
  }, alt="Estimated wage differences and 95% confidence intervals by model.")
  output$estimate_table <- renderTable({
    x <- model_rows()
    data.frame(Model=x$model, Occupations=x$n, Estimate=fmt_pct(x$wage_pct),
               "95% confidence interval"=paste(fmt_pct(x$ci_low_pct),"to",fmt_pct(x$ci_high_pct)),
               check.names=FALSE)
  }, striped=TRUE, width="100%", align="lrrl")
  filtered <- reactive({
    x <- d
    if (!is.null(input$family) && nzchar(input$family)) x <- x[x$family == input$family,]
    rng <- if (is.null(input$exposure)) c(0,100) else input$exposure
    x <- x[x$score >= rng[1] & x$score <= rng[2],]
    query <- if (is.null(input$query)) "" else trimws(tolower(input$query))
    if (nzchar(query)) x <- x[grepl(query,tolower(paste(x$occupation,x$soc_code)),fixed=TRUE),]
    x
  })
  output$sample_size <- renderText(sprintf("%s of %s matched occupations shown.",
                                            format(nrow(filtered()),big.mark=","),nrow(d)))
  output$scatter <- renderPlot({
    x <- filtered()
    validate(need(nrow(x)>0,"No occupations match these filters. Try widening the range."))
    use_log <- isTRUE(input$log_scale)
    y <- if (use_log) log10(x$median_annual_wage) else x$median_annual_wage
    par(mar=c(4.2,5.25,.8,.8),mgp=c(2.75,1,0))
    plot(x$score,y,pch=19,col=adjustcolor("#177d73",.47),cex=1.02,yaxt="n",xlim=c(0,100),
         xlab="AI exposure score (0 to 100)",ylab="Median annual wage",bty="n")
    ticks <- if (use_log) log10(c(25000,50000,100000,200000,300000)) else pretty(y)
    axis(2,at=ticks,labels=usd(if (use_log) 10^ticks else ticks),las=1,cex.axis=.78)
    if (nrow(x)>=10 && length(unique(x$score))>1) {
      abline(lm(y ~ x$score),col="#884a21",lwd=2)
    }
  },alt="Scatterplot of AI exposure score and median annual wage for selected occupations.")
  output$selected <- renderText({
    x <- filtered()
    if (nrow(x)==0) return("")
    if (is.null(input$pick)) return("Click a point for its occupation name and wage.")
    raw_y <- if (isTRUE(input$log_scale)) log10(x$median_annual_wage) else x$median_annual_wage
    i <- which.min(((x$score-input$pick$x)/100)^2 +
        ((raw_y-input$pick$y)/max(diff(range(raw_y)),if(isTRUE(input$log_scale)) 0.05 else 10000))^2)
    paste(x$occupation[i],"|",round(x$score[i],1),"exposure |",usd(x$median_annual_wage[i]),"median annual wage")
  })
  output$ranked <- renderTable({
    x <- filtered()
    validate(need(nrow(x)>0,"No occupations match these filters."))
    x <- head(x[order(-x$score,x$occupation),],8)
    data.frame(Occupation=x$occupation, SOC=x$soc_code, Exposure=round(x$score,1),
               "Median wage"=usd(x$median_annual_wage),check.names=FALSE)
  }, digits=1, striped=TRUE, width="100%", align="llrr")
  output$download <- downloadHandler(filename=function() "filtered_occupations.csv",
                                       content=function(file) write.csv(filtered(),file,row.names=FALSE))
}
shinyApp(ui,server)
