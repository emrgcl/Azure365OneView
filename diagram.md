
```mermaid
graph TD
    subgraph M365
        A[<img src="http://localhost:5500/icons/m365.svg" width="51000" height="100">M365]
    end

    subgraph Logic Apps
     B[<img src="./icons/02631-icon-service-Logic-Apps.svg" width="51000" height="100"> la-a365ov-M365SecureScore]
     C[<img src="./icons/02631-icon-service-Logic-Apps.svg" width="51000" height="100"> la-a365ov-controlprofiles]
     D[<img src="./icons/02631-icon-service-Logic-Apps.svg" width="51000" height="100"> la-a365ov-spns] 
     E[<img src="./icons/02631-icon-service-Logic-Apps.svg" width="51000" height="100"> la-a365ov-users]
     P[<img src="./icons/02631-icon-service-Logic-Apps.svg" width="51000" height="100"> la-a365ov-reliability]
     Q[<img src="./icons/02631-icon-service-Logic-Apps.svg" width="51000" height="100"> la-a365ov-DevSecOps]  
    end

    subgraph Arc Extensions
    F[<img src="http://localhost:5500/icons/10124-icon-service-Azure-SQL-VM.svg" width="51000" height="100"> SQL Assessment] 
    end

    subgraph Log Analytic Worspaces
    H[<img src="http://localhost:5500/icons/00009-icon-service-Log-Analytics-Workspaces.svg" width="51000" height="100"> Sentinel WS] 
    I[<img src="http://localhost:5500/icons/00009-icon-service-Log-Analytics-Workspaces.svg" width="51000" height="100"> Asessment WS] 
    end

    subgraph Resource Graph
    J[<img src="http://localhost:5500/icons/10318-icon-service-Resource-Graph-Explorer.svg" width="51000" height="100"> Azure Resource Graph] 
    end

    subgraph Workbook
    K[<img src="http://localhost:5500/icons/02189-icon-service-Azure-Workbooks.svg" width="51000" height="100"> Azure Monitor Workbook]
    end
    
    subgraph Sentinel Connectors
    L[<img src="http://localhost:5500/icons/10248-icon-service-Azure-Sentinel.svg"  width="51000" height="100"> Microsoft Entra ID]
    M[<img src="http://localhost:5500/icons/10248-icon-service-Azure-Sentinel.svg"  width="51000" height="100"> Microsoft Defender XDR]
    N[<img src="http://localhost:5500/icons/10248-icon-service-Azure-Sentinel.svg" width="51000" height="100"> Microsoft Defender for Cloud]
    O[<img src="http://localhost:5500/icons/10248-icon-service-Azure-Sentinel.svg"  width="51000" height="100"> Microsoft Defender for Endpoint]
    end

    subgraph Defender For Cloud
    P[<img src="http://localhost:5500/icons/10241-icon-service-Microsoft-Defender-for-Cloud.svg"  width="51000" height="100"> Microsoft Defender for Cloud]
    end

    A -->|Data Flow| B
    A -->|Data Flow| C
    A -->|Data Flow| D
    A -->|Data Flow| E

    J -->|Data Flow| P
    J -->|Data Flow| Q

    B -->|Data Flow| H
    C -->|Data Flow| H
    D -->|Data Flow| H
    E -->|Data Flow| H
    F -->|Data Flow| I

    L -->|Data Flow| H
    M -->|Data Flow| H
    N -->|Data Flow| H
    O -->|Data Flow| H
 
    H -->|Data Flow| K
    I -->|Data Flow| K
    J -->|Data Flow| K

    P -->|Data Flow| J 
    
```


