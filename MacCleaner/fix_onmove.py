import sys

def fix_file(filepath):
    with open(filepath, 'r') as f:
        content = f.read()

    # Find .onMoveCommand {
    start_idx = content.find("                    .onMoveCommand {")
    if start_idx == -1: return
    
    # Find the end of .onChange(of: focusRightPanel)
    end_idx = content.find("                    }", content.find(".onChange(of: focusRightPanel)")) + 21
    
    block = content[start_idx:end_idx]
    
    # Remove block
    content = content[:start_idx] + content[end_idx:]
    
    # Insert before the last closing brace of the main VStack
    
    if "SectorScannerView" in filepath:
        insert_point = content.find("                .border(width: 1, edges: [.top], color: neonCyan)")
        insert_point = content.find("\n", insert_point) + 1
        content = content[:insert_point] + block + "\n" + content[insert_point:]
    
    elif "AppUninstallerView" in filepath:
        insert_point = content.find("                .border(width: 1, edges: [.top], color: neonCyan)")
        insert_point = content.find("\n", insert_point) + 1
        content = content[:insert_point] + block + "\n" + content[insert_point:]
        
    elif "DuplicateHunterView" in filepath:
        insert_point = content.find("                .border(width: 1, edges: [.top], color: neonCyan)")
        insert_point = content.find("\n", insert_point) + 1
        content = content[:insert_point] + block + "\n" + content[insert_point:]
        
    elif "SystemPurgeView" in filepath:
        insert_point = content.find("                .border(width: 1, edges: [.top], color: neonCyan)")
        insert_point = content.find("\n", insert_point) + 1
        content = content[:insert_point] + block + "\n" + content[insert_point:]
        
    elif "ForgottenSectorsView" in filepath:
        # Find the footer HStack padding
        insert_point = content.find("                .padding()", content.find("// Footer"))
        insert_point = content.find("\n", insert_point) + 1
        content = content[:insert_point] + block + "\n" + content[insert_point:]

    with open(filepath, 'w') as f:
        f.write(content)

fix_file('/Users/rajkumar/Desktop/Raj/iOS/MacCleaner/MacCleaner/SectorScannerView.swift')
fix_file('/Users/rajkumar/Desktop/Raj/iOS/MacCleaner/MacCleaner/AppUninstallerView.swift')
fix_file('/Users/rajkumar/Desktop/Raj/iOS/MacCleaner/MacCleaner/DuplicateHunterView.swift')
fix_file('/Users/rajkumar/Desktop/Raj/iOS/MacCleaner/MacCleaner/SystemPurgeView.swift')
fix_file('/Users/rajkumar/Desktop/Raj/iOS/MacCleaner/MacCleaner/ForgottenSectorsView.swift')
