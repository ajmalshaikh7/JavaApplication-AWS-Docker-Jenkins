FROM tomcat:9.0-jre8-temurin
COPY target/java-tomcat-maven-example.war /usr/local/tomcat/webapps/ROOT.war
