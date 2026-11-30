/**
 * The handoff reply panel on a Task page. Synthetic data, fictional company.
 *
 * A handoff from the Digital Success OS arrives as a Task whose comments hold the drafted
 * reply, the customer's words and what the agent already did. The panel shows them, lets the
 * person edit the reply, and completes the task with an outcome in one click.
 *
 * The demo's customers are fictional, so the reply is logged on the account as an email
 * activity, not sent. In production, the same button would send it from the rep's address.
 */
public with sharing class HandoffReplyController {
    public class Handoff {
        @AuraEnabled public String subject;
        @AuraEnabled public String description;
        @AuraEnabled public String status;
        @AuraEnabled public String accountName;
    }

    @AuraEnabled(cacheable=true)
    public static Handoff getHandoff(Id taskId) {
        Task t = [SELECT Subject, Description, Status, What.Name FROM Task WHERE Id = :taskId];
        Handoff h = new Handoff();
        h.subject = t.Subject;
        h.description = t.Description;
        h.status = t.Status;
        h.accountName = t.What == null ? null : t.What.Name;
        return h;
    }

    /** Log the reply on the account and complete the task with the person's outcome. */
    @AuraEnabled
    public static void sendAndComplete(Id taskId, String reply, String outcome) {
        if (String.isBlank(reply)) {
            throw new AuraHandledException('The reply is empty.');
        }
        Task t = [SELECT Id, WhatId, WhoId, Description FROM Task WHERE Id = :taskId];
        insert new Task(
            Subject = 'Email: reply to the customer',
            Description = reply,
            TaskSubtype = 'Email',
            Status = 'Completed',
            ActivityDate = Date.today(),
            WhatId = t.WhatId,
            WhoId = t.WhoId
        );
        String closing = '\n\nREPLY SENT\n' + reply
            + '\n\nOUTCOME\n• Closed in Salesforce. Outcome: '
            + (String.isBlank(outcome) ? 'resolved' : outcome.replace('_', ' ')) + '.';
        String description = (t.Description == null ? '' : t.Description) + closing;
        t.Description = description.length() > 32000 ? description.substring(0, 32000) : description;
        t.Status = 'Completed';
        update t;
    }
}
